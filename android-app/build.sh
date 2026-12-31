#!/usr/bin/env bash
# DeepSeek Harness 手机版 APK 构建脚本
# 需要开发环境（runtime/dshroot/.dsh 等），路径可通过环境变量覆盖
set -e
# 开发环境主目录（runtime/dshroot/.dsh 所在位置）
H="${DSH_DEV_HOME:-/data/data/com.coomi.android/files/home}"
source "$H/build/env.sh"

# 本脚本所在目录（android-app/）
P="$(cd "$(dirname "$0")" && pwd)"
# android.jar 放 android-app/sdk/（可 export ANDROID_JAR 覆盖）
AJ="${ANDROID_JAR:-$P/sdk/android.jar}"
# javac 所在目录：优先 JAVA_BIN，否则从 DSH_DEV_HOME 推导（devhome 与 usr 同在 buildenv 下）
JAVA="${JAVA_BIN:-$H/../usr/lib/jvm/java-17-openjdk/bin}"
[ -x "$JAVA/javac" ] || { echo "!! 找不到 javac：$JAVA/javac（请 export JAVA_BIN=.../java-17-openjdk/bin）"; exit 1; }
# classpath 分隔符：Windows(Git Bash) 用 ';'，POSIX/Android 用 ':'（Windows 的 Java 程序不认 ':' 分隔）
# Windows 上 d8/apksigner 是 .bat（bash 不会自动补 .bat 后缀，显式指定）
CP_SEP=":"
D8="d8"
APKSIGNER="apksigner"
case "$(uname -s 2>/dev/null)" in
  MINGW*|MSYS*|CYGWIN*) CP_SEP=";"; D8="d8.bat"; APKSIGNER="apksigner.bat" ;;
esac
# 变体表：appId / 端口 / 外部目录 / 显示名 / 默认密钥文件名的单一真源。
# 本版：**只有社区版**（official / lite / compat 已删；见 variants.sh 头部说明）。
[ -f "$P/variants.sh" ] || { echo "!! 缺少 android-app/variants.sh（变体表）"; exit 1; }
. "$P/variants.sh"

# 签名密钥：默认用仓库内公开的 community.jks（口令公开，只用于社区自助构建）。
# DSH_KEYSTORE 可覆盖（正式分发请用 --keystore 指定自己的密钥）。
KEY="${DSH_KEYSTORE:-$P/$V_KEY_FILE}"

# 产物路径（社区版）：DeepSeekHarness-community.apk
APK_OUT="${DSH_APK_OUT:-$P/DeepSeekHarness${V_SUFFIX}.apk}"

# ============================================================================
# 提交前两道轻量闸门（本版）
# ============================================================================
# 闸门 1：设备端会执行/加载的**文本**文件不得有 CRLF 行尾（*.md 文档不管）。
#   `/system/bin/sh` 遇到 CRLF 会把 \r 当成命令名的一部分（报 "not found"）；
#   overlay 是字节级补丁快照（apply.sh 直接 tar 覆盖回内核树），行尾被改写会污染补丁。
# ⚠ 判据实现有讲究（实测踩过两次）：
#   · 本仓库主要在 Git Bash(MSYS) 下构建，那里的 grep 处于**文本模式**，会把 CRLF 当行尾直接吞掉
#     —— `grep -rl $'\r'` / `grep -rl $'\r$'` 都**查不出来**（假阴性）；
#   · 改用 `grep -U` 又能查出来，但会把二进制也算上 —— overlay 里的 `pty.node` 是 ELF，
#     字节里天然含 0x0D（假阳性，实测因此误拦过一次构建）。
#   · 所以这里用 `tr '\n' '\001'` 先把 LF 换成 SOH，再找 "\r\001"：只命中真正的 CRLF 行尾，
#     不受文本模式影响，也不会撞上二进制里的孤立 0x0D。
_lf_hit=""
for _f in $(find "$P/../dsh-patches/apply.sh" "$P/../dsh-patches/overlay" "$P/../mobile-patch" \
              "$P/../payload-extra" "$P/../tools/diag" \
              -type f ! -name '*.md' 2>/dev/null); do
  if LC_ALL=C tr '\n' '\001' < "$_f" 2>/dev/null | LC_ALL=C grep -q "$(printf '\r\001')"; then
    _lf_hit="$_lf_hit$_f
"
  fi
done
if [ -n "$_lf_hit" ]; then
  echo "!! 以下文件是 CRLF 行尾（设备端/overlay 必须纯 LF）："
  printf '%s' "$_lf_hit" | head -5
  exit 1
fi
echo "  LF 闸门：apply.sh / overlay / mobile-patch / payload-extra / tools/diag 无 CRLF 行尾 ✓"

# 闸门 2：Java 语法体检（字符串/注释感知的括号配平 + "中文引号混入代码"这类低级错误）。
#   不是编译器，只是让"改 Java 时写坏了"在打包前就暴露。
#   ⚠ 解释器要**探测到真能跑**的：Windows 上 `command -v python3` 常命中应用商店的假 python
#     （执行即失败/退出码 49），所以这里用 `-c 'import sys'` 试跑，失败就换下一个；
#     一个都没有就跳过并明确说明（不阻塞构建）。
PY_BIN=""
for _c in python3 python py; do
  _p="$(command -v "$_c" 2>/dev/null || true)"
  if [ -n "$_p" ] && "$_p" -c 'import sys' >/dev/null 2>&1; then PY_BIN="$_p"; break; fi
done
[ -n "$PY_BIN" ] || { echo "!! 需要 Python 3 处理 Android 运行时"; exit 1; }
find "$P/src" -name '*.java' -print0 | xargs -0 "$PY_BIN" "$P/../tools/java-syntax-sanity.py"

echo "== 0/7 组装 payload =="
# v1.19.0 硬闸门：payload 里的 JSON/YAML 绝不能带 UTF-8 BOM ——
# node 的 JSON.parse 会因为 BOM 直接抛 SyntaxError，表现为"引擎起不来"（真机实锤过一次）。
# 本版：改为检查**真正进包的 staging 树**（以前查 devhome 的 dshroot，而它现在只有运行时，
# 没有 dshroot；查 staging 才是"进包内容"的事实）。调用点在 staging 组装完成之后。
bom_gate() {
  _hit=$(find "$P/staging/dshroot" "$P/staging/dshhome" \( -name '*.json' -o -name '*.yml' -o -name '*.yaml' \) -type f 2>/dev/null \
    | xargs -r grep -l $'^\xEF\xBB\xBF' 2>/dev/null | head -5)
  if [ -n "$_hit" ]; then
    echo "!! 以下文件带 UTF-8 BOM，会让引擎解析失败（请用无 BOM 的 UTF-8 重写）："
    echo "$_hit"
    exit 1
  fi
  echo "  BOM 闸门：staging 内 JSON/YAML 无 BOM ✓"
}
# 注意：前端补丁（mobile-patch/inject.sh）**不在这里**打 —— 它必须打在真正进包的 staging 上，
# 见下面「补丁层」之后的「前端补丁」段（v1.24 改动：以前打在上游 payload 的 devhome 上，
# 那既让构建变成"有状态"，也在 asset 内核/运行时模式下直接失效）。

rm -rf "$P/staging" "$P/out" "$P/assets"
mkdir -p "$P/staging/runtime/bin" "$P/staging/runtime/lib" \
         "$P/staging/runtime/etc" \
         "$P/staging/bin" "$P/staging/dshroot" \
         "$P/staging/dshhome/profiles/web" "$P/assets"

# Termux 共存修复（v1.7.4）：内置 node 在 Termux 环境编译，OPENSSLDIR 编译死为
# /data/data/com.termux/files/usr。装了 Termux 的设备读其 openssl.cnf 触发 EACCES，
# node 启动即崩；没装 Termux 时靠 ENOENT 静默才碰巧正常。App 启动引擎时注入
# OPENSSL_CONF 指向本文件（最小配置，显式激活内置 default provider，无需外部模块）。
cat > "$P/staging/runtime/etc/openssl.cnf" <<'EOF'
openssl_conf = openssl_init

[openssl_init]
providers = provider_sect

[provider_sect]
default = default_sect

[default_sect]
activate = 1
EOF

# 本版（W3）：runtime/bin 里的**全部**文件都要进包 —— GNU 工具集（grep/sed/gawk/coreutils/
# findutils/diffutils/patch/less/tar/zip/unzip/xz/zstd/jq/openssl）与 W5 的设备内构建链
# （aapt2/ecj/dx）。此前这里只挑 node/rg/curl 三个复制，新工具会静默留在 devhome 里不生效。
if [ -d "$H/runtime/bin" ]; then
  for _f in "$H/runtime/bin"/*; do
    [ -f "$_f" ] || continue
    cp -L "$_f" "$P/staging/runtime/bin/$(basename "$_f")"
    chmod 755 "$P/staging/runtime/bin/$(basename "$_f")"
  done
  echo "  runtime/bin: $(ls -1 "$P/staging/runtime/bin" | wc -l | tr -d ' ') 个文件（含 GNU 工具集）"
fi
# runtime/share：terminfo（less/clear 用）、gawk 的库等。引擎 env 会把 TERMINFO 指到这里。
if [ -d "$H/runtime/share" ]; then
  mkdir -p "$P/staging/runtime/share"
  ( cd "$H/runtime/share" && tar cf - . ) | ( cd "$P/staging/runtime/share" && tar xf - )
  echo "  runtime/share: $(du -sh "$P/staging/runtime/share" | cut -f1)"
fi


# ============================================================================
# W5：设备内 apksig（AOSP apksig，Apache-2.0）—— 让设备端能自己 verify / sign APK
#
# 为什么这么做：设备上 Termux 的 apksigner 要拖 openjdk-21（闭包 305.8 MB）；而 AOSP 的 apksig
# **不需要 JVM**：把 build-tools 里的 `lib/apksigner.jar` 用 d8 编成 dex，交给 `app_process` 跑即可。
# 实测（维护者在设备上验过）：`app_process … com.android.apksigner.ApkSignerTool --version` → 0.9，
# `verify --verbose --print-certs` 认系统包，`sign --ks community.jks` 产物证书 SHA-256 = 社区证书。
#
# 构建期生成而不是入库：dex 有 1 MB 且随 SDK 版本变 → 每次构建从**本机 build-tools** 现场生成，
# 既不用往仓库塞二进制，也不会和 SDK 版本脱节。架构无关（dex 不是 ELF）→ 模拟器包同样带上。
#
# 三个实测坑（都处理了）：
#   1) dex 必须**不可写**：Android 14+ 的 ART 拒载可写 dex（`Writable dex file is not allowed`，
#      进程直接 SIGABRT）→ 这里 chmod 444，并由 App 的 secureDexFiles() 每次启动兜底；
#   2) `--ks-type PKCS12` **必给**（否则 keystore 类型判定失败）→ 包装脚本在 `sign` 时自动补；
#   3) `--v1-signing-enabled false` 更干净（现代设备只看 v2/v3）→ 包装脚本在 `sign` 时自动补。
# ============================================================================
APKSIG_JAR="$APK_TOOLS/lib/apksigner.jar"
if [ -f "$APKSIG_JAR" ]; then
  mkdir -p "$P/staging/runtime/lib/apksig"
  _dex_tmp="$P/out/apksig-dex"
  rm -rf "$_dex_tmp"; mkdir -p "$_dex_tmp"
  if "$D8" --min-api 26 --output "$_dex_tmp" "$APKSIG_JAR" >/dev/null 2>&1 && [ -f "$_dex_tmp/classes.dex" ]; then
    cp -f "$_dex_tmp/classes.dex" "$P/staging/runtime/lib/apksig/classes.dex"
    chmod 444 "$P/staging/runtime/lib/apksig/classes.dex"
    _dex_n=$(wc -c < "$P/staging/runtime/lib/apksig/classes.dex" | tr -d ' ')
    [ "$_dex_n" -ge 500000 ] || { echo "!! apksig dex 只有 $_dex_n 字节，明显不对"; exit 1; }
    echo "  apksig: runtime/lib/apksig/classes.dex（$_dex_n 字节，src=build-tools/$BT_NAME）"
  else
    echo "  !! apksig dex 生成失败（d8 处理 $APKSIG_JAR）—— 设备端签名/校验将不可用"
    exit 1
  fi
  rm -rf "$_dex_tmp"
  cat > "$P/staging/runtime/bin/apksigner" <<'APKSIGNER_EOF'
#!/system/bin/sh
# 设备内 apksigner（AOSP apksig，Apache-2.0）—— 不依赖 JVM：CLASSPATH + app_process 跑预编译 dex。
# 用法与官方 apksigner 一致（sign / verify / …）；下面替你补上两个实测必给的参数：
#   · sign 时自动加 --ks-type PKCS12（不加会报 keystore 类型判定失败）
#   · sign 时自动加 --v1-signing-enabled false（现代设备只看 v2/v3；要 v1 就自己再传 true 覆盖）
set -e
SELF_DIR="$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)"
DEX="$SELF_DIR/../lib/apksig/classes.dex"
[ -f "$DEX" ] || { echo "apksigner: 缺 dex：$DEX" >&2; exit 1; }
# Android 14+ 的 ART 拒载可写 dex → 每次确保只读（zip 不带权限位）
chmod 444 "$DEX" 2>/dev/null || true
if [ "${1:-}" = "sign" ]; then
  shift
  _has_kstype=0; _has_v1=0
  for a in "$@"; do
    case "$a" in --ks-type*) _has_kstype=1 ;; --v1-signing-enabled*) _has_v1=1 ;; esac
  done
  _extra=""
  [ "$_has_kstype" = 1 ] || _extra="$_extra --ks-type PKCS12"
  [ "$_has_v1" = 1 ] || _extra="$_extra --v1-signing-enabled false"
  # ⚠ 实测（安卓 agent 报告）：payload 的 liblzma/libz 会盖住系统库 → app_process 起来后报
  #   `cannot locate symbol "Xzs_Construct" referenced by "/system/lib64/libunwindstack.so"`。
  #   所以给 app_process **干净的环境**：LD_LIBRARY_PATH 只留系统库目录，并补 ANDROID_ROOT/DATA。
  # shellcheck disable=SC2086
  CLASSPATH="$DEX" ANDROID_DATA=/data ANDROID_ROOT=/system \
    LD_LIBRARY_PATH=/system/lib64:/system/lib \
    exec app_process /system/bin com.android.apksigner.ApkSignerTool sign $_extra "$@"
fi
CLASSPATH="$DEX" ANDROID_DATA=/data ANDROID_ROOT=/system \
  LD_LIBRARY_PATH=/system/lib64:/system/lib \
  exec app_process /system/bin com.android.apksigner.ApkSignerTool "$@"
APKSIGNER_EOF
  chmod 755 "$P/staging/runtime/bin/apksigner"
else
  echo "  !! 找不到 $APKSIG_JAR（build-tools 的 lib/apksigner.jar）—— 跳过设备内 apksig"
fi

# 基础归档中的 Node 26.4 不满足新内核要求。只修改 staging，保留下载缓存。
find "$H/runtime/lib" -maxdepth 1 -type f -exec cp -L {} "$P/staging/runtime/lib/" \;
"$PY_BIN" "$P/../tools/install-android-node.py" "$P/staging/runtime"
# Termux 归档混用空格、Tab 和 CRLF。设备端按 Tab 拆分。
normalize_links() {
  # 设备只遍历一次清单。直接指向实体文件，避免别名排序影响首启。
  "$PY_BIN" - "$1" <<'PYLINKS'
import sys
from pathlib import Path

links = {}
for line in Path(sys.argv[1]).read_text().splitlines():
    fields = line.split()
    if not fields or fields[0].startswith("#"):
        continue
    alias, target = fields
    if alias in links and links[alias] != target:
        raise ValueError(f"conflicting targets for {alias}")
    links[alias] = target
for alias in sorted(links):
    target, seen = links[alias], {alias}
    while target in links:
        if target in seen:
            raise ValueError(f"circular alias {alias}")
        seen.add(target)
        target = links[target]
    print(alias, target, sep="\t")
PYLINKS
}
normalize_links "$P/staging/runtime/lib/LINKS.txt" > "$P/staging/runtime/lib/LINKS.tmp"
mv "$P/staging/runtime/lib/LINKS.tmp" "$P/staging/runtime/lib/LINKS.txt"

# bin 的别名同理：W3 的 coreutils 是**一个多调用二进制 + 100 个别名**，包内只留二进制，
# 别名由设备端 applyLinks 重建（与 soname 别名同构，不占 APK 字节）。
if [ -f "$H/runtime/bin/LINKS.txt" ]; then
  normalize_links "$H/runtime/bin/LINKS.txt" > "$P/staging/runtime/bin/LINKS.txt"
  echo "  runtime/bin/LINKS.txt: $(wc -l < "$P/staging/runtime/bin/LINKS.txt" | tr -d ' ') 条别名（Tab 分隔；设备端重建）"
fi

# W3 自检：GNU 工具集真的进包了（少一个就说明 fetch-runtime 用的是旧资产 / devhome 没更新）
for _t in grep sed gawk coreutils tar zip unzip jq openssl; do
  [ -f "$P/staging/runtime/bin/$_t" ] || { echo "!! runtime/bin 缺少 $_t（GNU 工具集没进包：检查运行时资产 pin / devhome）"; exit 1; }
done
echo "  GNU 工具集自检：grep sed gawk coreutils tar zip unzip jq openssl 均在包内 ✓"

# v1.18（B8）：按 LINKS.txt 把"别名文件"从包里剔掉 —— 只留真实文件 + LINKS.txt，
# 由 App 解压时的 applyLinks()（硬链 → 软链 → 复制兜底）重建这些名字。
# 收益：设备侧不再有 ICU 三份独立 inode（实测 −73MB），包内也少一份压缩体积。
# 需要旧行为（包内自带实体别名，排查链接问题时最省事）：export DSH_MATERIALIZE_LINKS=1
if [ -z "$DSH_MATERIALIZE_LINKS" ]; then
  _removed=0
  while IFS=$'\t' read -r _link _target; do
    case "$_link" in ""|\#*) continue ;; esac
    [ -n "$_target" ] || continue
    if [ -f "$P/staging/runtime/lib/$_link" ] && [ "$_link" != "$_target" ]; then
      rm -f "$P/staging/runtime/lib/$_link"
      _removed=$((_removed + 1))
    fi
  done < "$P/staging/runtime/lib/LINKS.txt"
  echo "  soname 别名（$_removed 个）不打进包，改由 App 解压时按 LINKS.txt 重建（硬链优先）"
fi

# soname 实体化（历史修复，v1.18 起默认**关闭**）：
#   · 为什么曾经要实体化：APK/jar 打包会把符号链接压平成普通内容，部分设备解压后又建不了软链
#     （FUSE/权限）→ node 启动报 "library libz.so.1 not found"。
#   · 为什么现在可以不做：App 解压后会调用 AccessibilityService 之外的 applyLinks()
#     （MainActivity.applyLinks，顺序 = 硬链 Os.link → 软链 → **复制兜底**），
#     按同一份 LINKS.txt 重建这些名字 —— 复制兜底保证任何设备都不会起不来。
#   · 实测代价（B8，2026-10-05 模拟器）：实体化会让 ICU 三份成为**独立 inode**，
#     设备侧多占 ~73MB、APK 内也多一份压缩体积（libicudata 33MB × 3）。
#   · 需要旧行为（例如排查链接问题）时：export DSH_MATERIALIZE_LINKS=1
if [ -n "$DSH_MATERIALIZE_LINKS" ]; then
  cd "$P/staging/runtime/lib"
  while IFS=$'\t' read -r _link _target; do
    case "$_link" in ""|\#*) continue ;; esac
    [ -n "$_target" ] || continue
    if [ ! -e "$_link" ] && [ -f "$_target" ]; then
      cp -L "$_target" "$_link"
      echo "  soname 实体化: $_link"
    fi
  done < LINKS.txt
  cd - >/dev/null
else
  echo "  soname 链接留给 App 解压时按 LINKS.txt 重建（硬链优先→软链→复制兜底），包内不留重复实体"
fi

# 模拟器调试可选开关（x86_64 + ndk_translation）：
# 转译器 /system/bin/ndk_translation_program_runner_binfmt_misc_arm64 自己是 x86_64，
# 它按「裸名」从 LD_LIBRARY_PATH 解析 libz.so / libssl.so / libcrypto.so。
# 若这三个裸名指向 arm64 副本 → 转译器报
#   CANNOT LINK EXECUTABLE ... is for EM_AARCH64 (183) instead of EM_X86_64 (62)
# 把 DSH_X64_BARE_LIBS 指向一个含 x86_64 版这三个库的目录即可在构建期一次做完
#（docs/开发指南.md 第六节原本要求解压后手工 push 进设备，且每次重解压都要重做）。
# 真机 arm64 不要设置这个变量；三个裸名库可从模拟器 /system/lib64/ 取。
if [ -n "$DSH_X64_BARE_LIBS" ]; then
  # ⚠⚠ v1.21 血泪警告：这个分支是给 **x86_64 模拟器**（ndk_translation）用的。
  #   用它构建的 APK 一旦装到**真机 arm64**，node 一启动就崩，日志只有寥寥几行：
  #     node: OpenSSL configuration error: … dlopen failed:
  #       ".../payload/runtime/lib/libz.so" is for EM_X86_64 (62) instead of EM_AARCH64 (183)
  #   而 payload 同步是"已存在文件不覆盖"，换 APK 也修不回来（只能卸载重装）。
  #   给真机构建时**不要**设置 DSH_X64_BARE_LIBS：
  #     · tools/build-apk.sh 默认不设；只有显式 `--emulator` 才设
  echo "⚠⚠ 正在使用模拟器(x86_64)适配构建：DSH_X64_BARE_LIBS=$DSH_X64_BARE_LIBS" >&2
  echo "⚠⚠ 这个 APK 不要装到真机 arm64（node 的 OpenSSL 会 dlopen 失败并直接崩溃）" >&2
  # ── x86_64 覆盖表：**目录里有几个就注入几个**（本版 起不再写死三个名字）──────────
  # 为什么必须可扩展：翻译运行器（host 侧 x86_64）会从 LD_LIBRARY_PATH（= runtime/lib）解析**它自己**
  # 需要的库，撞上同名 arm64 文件就 CANNOT LINK、引擎起不来。实测踩到两个：
  #   · libz / libssl / libcrypto（裸名，历史遗留）；
  #   · **liblzma.so.5.8.4**（带完整版本号 —— 引擎日志里就是这条；W3 之前就存在，与本仓库改动无关）。
  # 取法：从模拟器自身拉，按**目标名字**存进 $DSH_X64_BARE_LIBS（例：
  #   adb pull /system/lib64/liblzma.so .cache/x64libs/liblzma.so.5.8.4 ）。
  # 安全性：只覆盖"guest 侧没有引用"的库（node 的 DT_NEEDED 里没有 liblzma —— 实测确认）。
  _x64_n=0
  for _l in libz.so libssl.so libcrypto.so; do
    [ -f "$DSH_X64_BARE_LIBS/$_l" ] || { echo "!! DSH_X64_BARE_LIBS 缺少 $_l：$DSH_X64_BARE_LIBS"; exit 1; }
  done
  for _f in "$DSH_X64_BARE_LIBS"/*; do
    [ -f "$_f" ] || continue
    _n="$(basename "$_f")"
    cp -f "$_f" "$P/staging/runtime/lib/$_n"
    _x64_n=$((_x64_n + 1))
  done
  # 从 LINKS.txt 移除被覆盖的名字：否则 App 解压后会把它们重建为指向 arm64 的链接，覆盖掉刚注入的 x86_64 库。
  # ⚠ v1.18：**不要**再清空整个 LINKS.txt（旧的 DSH_X64_NO_LINKS 做法）。当时清空是因为
  #    "App 会按 LINKS.txt 把实体文件重建为软链、而 ndk_translation 下软链加载不了" —— 那是
  #    链接**实体化**时代的因果。现在 App 侧 applyLinks() 是**硬链优先**（Os.link），
  #    硬链对 guest 加载器就是普通文件，没有软链问题；带版本号的条目必须保留，
  #    否则 node 会报 "library libz.so.1 not found"。
  _x64_pat="$(cd "$DSH_X64_BARE_LIBS" && ls -1 | sed 's/\./\\./g' | paste -sd'|' -)"
  if [ -n "$_x64_pat" ]; then
    grep -v -E "^($_x64_pat)([[:space:]]|$)" \
      "$P/staging/runtime/lib/LINKS.txt" > "$P/staging/runtime/lib/LINKS.txt.x64"
    mv -f "$P/staging/runtime/lib/LINKS.txt.x64" "$P/staging/runtime/lib/LINKS.txt"
  fi
  if [ -n "$DSH_X64_NO_LINKS" ]; then
    echo "  [模拟器] 注意：DSH_X64_NO_LINKS 自 v1.18 起不再清空 LINKS.txt（硬链优先已足够，清空会让 node 缺 libz.so.1）"
  fi
  echo "  [模拟器] 已注入 x86_64 覆盖库 $_x64_n 个（$(cd "$DSH_X64_BARE_LIBS" && ls -1 | paste -sd' ' -)）并从 LINKS.txt 移除对应条目"

  # ── 本版（W3）：模拟器构建**排除** arm64-only 的工具集与其新库 ──────────────────
  # 为什么必须排：ndk_translation 的运行器（host 侧 x86_64）会从 LD_LIBRARY_PATH（= runtime/lib）
  # 解析**它自己**需要的库；W3 带进来的 arm64 新库（libpng16 / libpcre2-8 / libgmp …）会盖住
  # 对应的 x86_64 版本 → 每次 arm64 exec 都
  #   CANNOT LINK EXECUTABLE "/system/bin/ndk_translation_program_runner_binfmt_misc_arm64":
  #   ".../runtime/lib/libpng16.so" is for EM_AARCH64 (183) instead of EM_X86_64 (62)
  # → **引擎直接起不来**（实测：App 进程在、无 "engine token url captured"）。
  # 既有的 x86_64 覆盖只处理了 libz/libssl/libcrypto 三个裸名，新增库覆盖不到 → 这里整份排除。
  # 模拟器包的用途是 UI/流程测试；GNU 工具与设备内构建链是 arm64-only，真机包照常带全套。
  _X64_EXCL="$P/../config/runtime-tools-files.txt"
  if [ -f "$_X64_EXCL" ]; then
    _ex=0
    while IFS= read -r _rel; do
      _rel="${_rel%$'\r'}"        # 容忍 CRLF 清单（Windows 上写文件极易带上 \r，实测踩过）
      case "$_rel" in ""|\#*) continue ;; esac
      if [ -e "$P/staging/$_rel" ]; then
        rm -f "$P/staging/$_rel"
        _ex=$((_ex + 1))
      fi
    done < "$_X64_EXCL"
    echo "  [模拟器] 已排除 W3/W5 的 arm64-only 文件 $_ex 个（详见 config/runtime-tools-files.txt）"
    # 排除后自检：这些**W3/W5 新引入**的 arm64 库绝不能在包里（它们是绊倒翻译运行器的元凶）。
    # ⚠ 不要把 libpcre2-8.so* 列进来 —— 那是 ripgrep 的依赖，devhome **原本就有**
    #   （实测一直在 .cache/devhome/runtime/lib 里，旧模拟器包也带着，从未导致 CANNOT LINK）。
    for _bad in libpng16.so libgmp.so.10 libmpfr.so.6; do
      [ -e "$P/staging/runtime/lib/$_bad" ] && { echo "!! [模拟器] $_bad 仍在包内（会让引擎起不来）"; exit 1; }
    done
    [ -e "$P/staging/runtime/bin/coreutils" ] && { echo "!! [模拟器] runtime/bin/coreutils 仍在包内"; exit 1; }
    echo "  [模拟器] 排除自检通过：arm64-only 库与工具均不在包内 ✓"

    # 剪掉"目标已被排除"的别名条目：设备端 applyLinks 对目标不存在的条目会直接跳过
    # （`if (!src.exists()) continue;`），但完整性检查是按 LINKS.txt 的**条目数**预期别名的
    # → 不剪枝的话模拟器包每次启动都报 `别名=35/160` 的**假 DRIFT**（实测）。
    for _lf in "$P/staging/runtime/lib/LINKS.txt" "$P/staging/runtime/bin/LINKS.txt"; do
      [ -f "$_lf" ] || continue
      _ldir="$(dirname "$_lf")"
      _before=$(awk 'NF {n++} END {print n+0}' "$_lf")
      : > "$_lf.new"
      while IFS= read -r _ln; do
        _ln="${_ln%$'\r'}"
        case "$_ln" in ""|\#*) continue ;; esac
        _lk="$(printf '%s' "$_ln" | awk -F'\t' '{print $1}')"
        _tg="$(printf '%s' "$_ln" | awk -F'\t' '{print $2}')"
        [ -n "$_lk" ] && [ -n "$_tg" ] || continue
        [ -e "$_ldir/$_tg" ] && printf '%s\t%s\n' "$_lk" "$_tg" >> "$_lf.new"
      done < "$_lf"
      mv -f "$_lf.new" "$_lf"
      _after=$(awk 'NF {n++} END {print n+0}' "$_lf")
      echo "  [模拟器] $(basename "$(dirname "$_lf")")/LINKS.txt 剪枝：$_before → $_after 条"
    done
    if [ -z "$_X64_KEEP_BIN_ALIASES" ] && [ -f "$P/staging/runtime/bin/LINKS.txt" ]; then
      # bin 的别名目标（coreutils 等）已被整份排除 → 该文件此时通常已空；留着不影响（空文件即 0 条）
      :
    fi
  else
    echo "  !! [模拟器] 缺 config/runtime-tools-files.txt —— 无法排除 arm64-only 文件（引擎可能起不来）"
  fi
fi

mkdir -p "$P/staging/dshroot/lib"
# ── 内核树（本版：唯一来源 = 官方 npm registry + 仓库内冻结 lock）──────────────
# 由 tools/fetch-kernel.sh 安装（A2′，来历与实测见 android-app/kernel/README.md）；
# 该脚本自带构建缓存：第二次起直接从 .cache/kernel/*.tar 解出，不联网、不重装。
# 官方包是「干净」的，所以下面必须叠加 dsh-patches/overlay 补丁层。
KERNEL_SCRIPT="$P/../tools/fetch-kernel.sh"
[ -f "$KERNEL_SCRIPT" ] || { echo "!! 缺 tools/fetch-kernel.sh（内核树由它安装）"; exit 1; }
bash "$KERNEL_SCRIPT" "$P/staging/dshroot/lib" || { echo "!! 内核冻结安装失败"; exit 1; }
# 体积裁剪（B7；与旧 payload 路径的 tar --exclude 等价，实测省 ~76MB / ~12000 文件）：
#   1) node_modules/.bin —— 命令 shim（含 Windows 的 .cmd/.ps1），运行时不需要
#   2) *.map / *.d.ts / *.d.mts / *.d.cts —— sourcemap 与 TypeScript 类型声明，纯 JS 运行时不需要
#   3) __pycache__ / *.pyc —— Python 字节码缓存，运行时按需自己生成
# ⚠ **不要**一刀切排除 *.md：dsh-agent-preset/skills/**/SKILL.md 与 skill 模板是运行时真读的。
# ⚠ 也不要排除 licenses —— MIT/Apache 分发要求随附声明。
find "$P/staging/dshroot/lib" -name '.bin' -type d -prune -exec rm -rf {} + 2>/dev/null || true
find "$P/staging/dshroot/lib" \
    \( -name '*.map' -o -name '*.d.ts' -o -name '*.d.mts' -o -name '*.d.cts' \
       -o -name '__pycache__' -o -name '*.pyc' \) -exec rm -rf {} + 2>/dev/null || true
echo "  内核树: 官方 registry 冻结安装 + 体积裁剪"

# B8（v1.20.1 起）：更细的裁剪 —— 内核升级到 0.2.1 后依赖从 530 涨到 1191 个包，
# 其中最大一块是 **重复的 zod 副本里的 TypeScript 源码**（src/**/*.ts，运行期永不加载）。
# 用 Python 精确裁剪：只动包根下的 test/docs/example、*.map/*.d.ts、src/**/*.ts、包根 *.md，
# 保留 LICENSE/NOTICE/SKILL.md 与 @noble 这类"src 就是运行时代码"的 js/json。
if [ -f "$P/../tools/trim-payload.py" ] && [ -n "${PY_BIN:-}" ]; then
  "$PY_BIN" "$P/../tools/trim-payload.py" "$P/staging/dshroot/lib" || echo "  ⚠ 精细裁剪失败（不阻断构建）"
fi

# B9（v1.20.1 起）：跨目录重复文件去重。0.2.1 内核里 zod 被复制 54 份（v3/v4 冲突），
# 同版本副本内容完全相同 → 包内只留一份，其余写进 dshroot/lib/LINKS-DEDUP.txt，
# 设备端解压后按 硬链→软链→复制 重建（与 runtime 的 LINKS.txt 同一套机制）。
if [ -f "$P/../tools/dedup-payload.py" ] && [ -n "${PY_BIN:-}" ]; then
  "$PY_BIN" "$P/../tools/dedup-payload.py" "$P/staging" || echo "  ⚠ 去重失败（不阻断构建）"
fi

# ============================================================================
# 校验每个上游文件与补丁结果，再安装 Android 专用文件。
OVERLAY_LIB="$P/../dsh-patches/overlay/lib"
CHANGES="$P/../dsh-patches/changes"
DEPS_DIR="$P/staging/dshroot/lib/node_modules"
node "$P/../dsh-patches/apply.mjs" "$P/staging/dshroot/lib"

# 前端补丁（mobile-patch）：对 **staging** 的 dsh-web-frontend/dist 注入
#   · 以前这步打在 devhome（上游 payload 的树）上 —— 构建因此"有状态"，而且 asset 模式下
#     devhome 里根本没有 dshroot，直接失败；现在只对真正进包的 staging 打补丁；
#   · 顺序放在内核/补丁层之后，保证我们的 mobile.css/mobile.js 覆盖在官方前端之上。
# ============================================================================
FE_DIST="$DEPS_DIR/@deepseek-ai/dsh-web-frontend/dist"
if [ -d "$FE_DIST" ]; then
  sh "$P/../mobile-patch/inject.sh" "$FE_DIST" || { echo "!! 前端补丁注入失败：$FE_DIST"; exit 1; }
  grep -q 'href="/mobile.css"' "$FE_DIST/index.html" || { echo "!! 前端补丁自检失败：index.html 未注入 mobile.css"; exit 1; }
  grep -q 'src="/mobile.js"' "$FE_DIST/index.html" || { echo "!! 前端补丁自检失败：index.html 未注入 mobile.js"; exit 1; }
  grep -q 'user-scalable=no' "$FE_DIST/index.html" || { echo "!! 前端补丁自检失败：viewport 未补 user-scalable=no"; exit 1; }
  echo "  前端补丁: mobile.css / mobile.js / viewport 已注入 staging"
else
  echo "!! 找不到前端 dist（内核树不对？）：$FE_DIST"; exit 1
fi

# ============================================================================
# 校验本次装配的代码，不能读取上次构建遗留的 staging。
esm_files=()
while IFS= read -r -d '' patch; do
  rel="${patch#"$CHANGES/"}"
  esm_files+=("$DEPS_DIR/${rel%.patch}")
done < <(find "$CHANGES" -type f -name '*.js.patch' -print0)
while IFS= read -r -d '' file; do
  esm_files+=("$P/staging/dshroot/lib/${file#"$OVERLAY_LIB/"}")
done < <(find "$OVERLAY_LIB" -type f -name '*.js' -print0)
for plugin in "$P"/../plugins/dsh-tool-*; do
  esm_files+=("$DEPS_DIR/@deepseek-ai/${plugin##*/}/lib/index.js")
done
node --experimental-vm-modules "$P/../tools/esm-syntax-check.mjs" "${esm_files[@]}"

# v1.21：内置默认插件 ds-harness-remote（维护者要求 Android 默认就装好它）——
# 等价于 `dsh plugin --profile web add github:blue-soda/ds-harness-remote`，但走**构建期内置**：
#   · 运行时装不了的原因（实测）：Android 侧 git 调用报 "Unable to get realpath of git"、
#     pnpm 对 github: 默认走 ssh、且该插件 git-hosted 需要 pnpm 允许 prepare 构建；
#   · **必须放到 profile 的 node_modules**（`dshhome/profiles/web/node_modules/`）：
#     实测 bundle 名是从 profile 解析的（`dsh plugin add` 也是装到那儿），
#     放 DSH 树会报 `ds-harness-remote: failed to import`；
#   · 插件自带构建产物（dist/index.js + dist/client.github.js），设备端无需再构建；
#   · 依赖自带齐全（qrcode/werift/ws/zod + 传递依赖）—— zod/ws/schemastery 其实 DSH 也有，
#     但版本要对得上才敢共用，这里自带给全（源文件 ~22MB，压缩进 APK 实测 +11MB）。
# vendor/ 是独立的 profile 插件，与修改内核依赖的 dsh-patches 分开维护。
VENDOR_PLUGIN="$P/../vendor/ds-harness-remote"
if [ -d "$VENDOR_PLUGIN" ]; then
  DEST="$P/staging/dshhome/profiles/web/node_modules/ds-harness-remote"
  mkdir -p "$DEST"
  ( cd "$VENDOR_PLUGIN" && tar cf - \
      --exclude='*.map' --exclude='*.d.ts' --exclude='*.d.mts' --exclude='*.d.cts' \
      --exclude='__pycache__' --exclude='*.pyc' \
      --exclude='./node_modules/*/test' --exclude='./node_modules/*/tests' \
      --exclude='./node_modules/*/docs' \
      . ) | ( cd "$DEST" && tar xf - )
  echo "内置插件 -> profiles/web/node_modules/ds-harness-remote ($(du -sh "$DEST" 2>/dev/null | cut -f1))"
else
  echo "⚠ 未找到 vendor/ds-harness-remote，跳过内置插件"
fi

# dshroot 版本标记：App 用它判断「外部 /sdcard/DeepSeekHarness/dshroot」是否需要补齐。
# 外部已有的文件永不覆盖（保留 AI 运行时修改），缺失文件才从 APK 补上。
DSHROOT_REV="$(date +%Y%m%d%H%M%S)"
echo "$DSHROOT_REV" > "$P/staging/dshroot/REVISION"
echo "$DSHROOT_REV" > "$P/assets/dshroot_revision.txt"

# 内核树布局标记：布局本身变了（如依赖树结构换了）必须全量重推 dshroot。
# 否则同内核升级走 fast 同步（只补白名单文件），整棵树仍是旧结构，修好的补丁包不生效。
# 本版：W3/W5 往 runtime/{bin,lib,share} 加了大批文件（GNU 工具集 + apksig dex）—— 布局变了，
#   必须 bump（实测：不 bump 时设备走 fast 同步，新文件根本没进去，`runtime/bin/apksigner`
#   在设备上不存在，而 APK 里明明有）。
DSHROOT_LAYOUT="hoisted-3"
echo "$DSHROOT_LAYOUT" > "$P/assets/dshroot_layout.txt"

# 内核版本标记（v1.5.2 慢启动修复）：REVISION 是构建时间戳，每次构建都变；
# App 用它区分「同内核升级（内容几乎不变，快速同步即可）」与「内核升级（新增文件，需全量补齐）」。
DSHROOT_PKG_JSON="$P/staging/dshroot/lib/node_modules/@deepseek-ai/dsh/package.json"
if [ -f "$DSHROOT_PKG_JSON" ]; then
  grep -m1 '"version"' "$DSHROOT_PKG_JSON" | sed -E 's/.*"version"[[:space:]]*:[[:space:]]*"([^"]+)".*/\1/' > "$P/assets/dshroot_kernel_version.txt"
  echo "  内核版本标记: $(cat "$P/assets/dshroot_kernel_version.txt")"
else
  echo "  !! 未找到 dsh/package.json，内核版本标记留空（App 将保守全量补齐）"
  : > "$P/assets/dshroot_kernel_version.txt"
fi

# ── 内核树清单（自修复功能 ①「清单式一致性证明」的随包数据）─────────────────────────
# 为什么必须有：项目历史反复出现"引擎起不来 → 只能清数据"，而每次都要人工猜是哪棵树/哪个文件坏了。
# 有了这份清单，App 的自检页能给出**具体哪个文件缺失/内容不符**，而不是"感觉坏了"。
# 位置：assets/kernel-manifest.tsv（未压缩文本，APK 内会被 deflate；App 侧流式读，无需 gzip 解码）。
# 时机：必须在这里 —— dshroot 已经完整拷进 staging、且 REVISION 标记已写，清单要覆盖最终形态。
# ⚠ 用**构建机自己的 node**，不是 staging 里那个（那是 arm64、给手机用的，PC 上跑不了，
#   而且 cp -L 后没有执行位 —— 第一版就是这么静默跳过、包出来了却没有清单）。
MANIFEST_GEN="$P/tools/manifest-gen.mjs"
[ -f "$MANIFEST_GEN" ] || { echo "!! 缺 tools/manifest-gen.mjs（应在 android-app/tools/ 下），中止构建"; exit 1; }
# BOM 闸门：到这一步 staging 的 dshroot/dshhome 都已组装完（含插件与前端补丁），检查最终形态
bom_gate
HOST_NODE="$(command -v node 2>/dev/null || true)"
if [ -n "$HOST_NODE" ]; then
  # 直接传 /d/... 形式的路径：Git Bash(MSYS) 会自动转成 Windows 形式给 node.exe（实测可行）；
  # 不要加 MSYS2_ARG_CONV_EXCL —— 那会得到 D:\d\dsh\... 这种被毁掉的路径。
  "$HOST_NODE" "$MANIFEST_GEN" "$P/staging/dshroot" "$P/assets/kernel-manifest.tsv" \
    || { echo "!! 内核树清单生成失败，中止构建"; exit 1; }
  [ -f "$P/assets/kernel-manifest.tsv" ] || { echo "!! 清单文件没生成出来，中止构建"; exit 1; }
  MLINES=$(wc -l < "$P/assets/kernel-manifest.tsv")
  [ "$MLINES" -ge 1000 ] || { echo "!! 内核树清单只有 $MLINES 行，明显不完整，中止构建"; exit 1; }
  echo "  内核树清单闸门：$MLINES 行 ✓（$(stat -c%s "$P/assets/kernel-manifest.tsv") 字节）"
else
  echo "  !! 构建机上找不到 node，无法生成内核树清单 —— 这条包的自检页会显示「本包不带清单」"
  echo "     （不是致命错误，但自修复功能 ①「清单式一致性证明」在这个包里不可用）"
fi

# ── 随包脚本：会话级自愈（自修复功能 ③「只降级坏附件那一条消息」）的执行工具 ────────────────
# 为什么必须有：坏附件（文件头合法但 IDAT 损坏的 PNG 等）一旦作为 tool_result 进历史，
# **每次请求都复现**，用户只能放弃整条会话（v1.15.1 记录过两条）。App 侧把它复制到私有目录后
# 交给 payload 自带的 node 执行（assets 不是真实路径，node 读不了）。
# 硬闸门：缺文件 / 明显截断 / 丢了关键函数 → 中止构建，避免"包出去了、修复功能却静默不可用"。
HEAL_SCRIPT="$P/tools/session-heal.mjs"
[ -f "$HEAL_SCRIPT" ] || { echo "!! 缺 tools/session-heal.mjs（会话级自愈的执行工具），中止构建"; exit 1; }
cp "$HEAL_SCRIPT" "$P/assets/session-heal.mjs" || { echo "!! 拷贝 session-heal.mjs 到 assets 失败，中止构建"; exit 1; }
HLINES=$(wc -l < "$P/assets/session-heal.mjs")
[ "$HLINES" -ge 100 ] || { echo "!! session-heal.mjs 只有 $HLINES 行，明显不完整，中止构建"; exit 1; }
grep -q 'function healSession' "$P/assets/session-heal.mjs" || { echo "!! session-heal.mjs 缺少 healSession 实现，中止构建"; exit 1; }
grep -q 'zstdCompressSync' "$P/assets/session-heal.mjs" || { echo "!! session-heal.mjs 缺少帧重压缩能力，中止构建"; exit 1; }
grep -q 'ATTACHMENT_CORRUPT' "$P/assets/session-heal.mjs" || { echo "!! session-heal.mjs 缺少坏附件分类，中止构建"; exit 1; }
echo "  会话自愈脚本闸门：$HLINES 行 ✓（assets/session-heal.mjs）"

# ── 随包脚本：会话管理（列表 / 删除到回收站 / 恢复 / 彻底删除）─────────────────────────────
# 用户 2026-10-04：App 里原来**没有删除会话的入口**，话题只能一直堆着。删的时候先移进回收站
# （<dshHome>/sessions-deleted，在 sessions 之外），真删只在回收站里做。
ADMIN_SCRIPT="$P/tools/session-admin.mjs"
[ -f "$ADMIN_SCRIPT" ] || { echo "!! 缺 tools/session-admin.mjs（会话管理），中止构建"; exit 1; }
cp "$ADMIN_SCRIPT" "$P/assets/session-admin.mjs" || { echo "!! 拷贝 session-admin.mjs 到 assets 失败，中止构建"; exit 1; }
ALINES=$(wc -l < "$P/assets/session-admin.mjs")
[ "$ALINES" -ge 100 ] || { echo "!! session-admin.mjs 只有 $ALINES 行，明显不完整，中止构建"; exit 1; }
grep -q 'function listSessions' "$P/assets/session-admin.mjs" || { echo "!! session-admin.mjs 缺少 listSessions，中止构建"; exit 1; }
grep -q 'sessions-deleted' "$P/assets/session-admin.mjs" || { echo "!! session-admin.mjs 缺少回收站逻辑，中止构建"; exit 1; }
echo "  会话管理脚本闸门：$ALINES 行 ✓（assets/session-admin.mjs）"


# ── payload/bin/bash ───────────────────────────────────────────────────────────
# v1.20：**优先用真 bash**（arm64 运行时资产自带 `bash/bin/bash`，随 tools/fetch-runtime.sh 解出）。
# 为什么必须真 bash：DSH 内置终端是这样起 shell 的 ——
#     bash --rcfile /data/.../cache/tmp/dsh-shell-XXXX/bashrc -i
# 那份 bashrc 是**纯 bash 语法**（BASH_VERSINFO / PROMPT_COMMAND / declare -p / 数组 / $'…'），
# 而 payload 里的 bash 原本只是 /system/bin/sh（mksh）的包装：mksh 既认不出 --rcfile，
# 也跑不了这份 rcfile → 终端面板报 `/system/bin/sh: --: unknown option` 并退出(1)。
# 取不到真 bash 时回退到「过滤 bash 专有参数 + -i」的 mksh 包装（终端能用但集成度低）。
# 注意：这里用 -f 而不是 -x —— Windows/NTFS 不保存可执行位，Git Bash 下 -x 恒为假。
# 真正 chmod 由 App 侧 setExecutables() 在解压后做（bin/bash 已在 execs 名单里）。
if [ -f "$H/bash/bin/bash" ]; then
  cp -L "$H/bash/bin/bash" "$P/staging/bin/bash"
  chmod +x "$P/staging/bin/bash"
  # bash 的共享库：runtime/lib 里通常已有（libreadline/libncursesw/libiconv/libandroid-support），
  # 缺哪个补哪个（引擎的 LD_LIBRARY_PATH 指向 runtime/lib，子进程继承）。
  mkdir -p "$P/staging/runtime/lib"
  for _so in "$H/bash/lib/"*.so*; do
    [ -e "$_so" ] || continue
    _base=$(basename "$_so")
    [ -e "$P/staging/runtime/lib/$_base" ] || cp -L "$_so" "$P/staging/runtime/lib/$_base"
  done
  echo "  payload/bin/bash <- 真 bash（$(wc -c < "$P/staging/bin/bash" | tr -d ' ') 字节）"
else
cat > "$P/staging/bin/bash" <<'EOF'
#!/system/bin/sh
# v1.20（回退版）：**不是真 bash**，而是 /system/bin/sh（mksh）的包装。
#   正常构建应带真 bash（$H/bash/bin/bash）；这里是没取到真 bash 时的兜底。
#   DSH 按 bash 语义传 `--rcfile <path>` / `--noprofile` / `--norc` / `--`，mksh 全不认 →
#   报 `/system/bin/sh: --: unknown option` 退出(1)。所以：
#     · 丢弃这些 bash 专有选项（**任意位置**，实测 `--` 会出现在中间；
#       `--rcfile` 后面还跟着一个路径，要连它一起丢）
#     · 丢完没参数时补 `-i`，真 PTY 里才有提示符
#     · 其余调用（如 `bash -c 'cmd'`）原样转发
# 诊断：argv 追加到 payload/dshhome/logs/bash-args.log（超 200 行清空）。
_self_dir=$(dirname "$0")
_log="$_self_dir/../dshhome/logs/bash-args.log"
mkdir -p "$_self_dir/../dshhome/logs" 2>/dev/null
if [ -d "$_self_dir/../dshhome/logs" ]; then
  if [ "$(wc -l < "$_log" 2>/dev/null || echo 0)" -gt 200 ]; then : > "$_log"; fi
  printf '%s ARGS: %s\n' "$(date '+%m-%d %H:%M:%S')" "$*" >> "$_log" 2>/dev/null
fi

_skip=0
_keep=""
for _a in "$@"; do
  if [ "$_skip" = "1" ]; then _skip=0; continue; fi
  case "$_a" in
    --rcfile|--init-file) _skip=1; continue ;;
    --rcfile=*|--init-file=*) continue ;;
    --noprofile|--norc|--|--login|--posix|--verbose|--debugger|--restricted) continue ;;
  esac
  _keep="$_keep$_a
"
done
_old_ifs=$IFS
IFS='
'
set -f                      # 关掉 glob，避免参数里的 * 被展开
set -- $_keep
set +f
IFS=$_old_ifs

[ "$#" -eq 0 ] && set -- -i
exec /system/bin/sh "$@"
EOF
  chmod +x "$P/staging/bin/bash"
  echo "  !! 未找到 \$H/bash/bin/bash，payload/bin/bash 用 mksh 回退包装"
  echo "     （arm64 运行时资产本应自带 bash/bin/bash；若缺，检查 tools/fetch-runtime.sh 解出的内容）"
fi
# 内置 pnpm（v1.15.3）：插件管理的「添加插件」全程 pnpm add，而 payload 原本不带 pnpm → 退出码 127，
# 三种输入（本地目录 / 包名 / GitHub 地址）全装不上。这里把 pnpm 的纯 JS bundle 一起打进 payload：
#   payload/bin/pnpm  ← wrapper（payload/bin 在引擎 PATH 上，所以插件管理器能直接找到 pnpm）
#   payload/pnpm/     ← pnpm 本体（bin/pnpm.cjs + dist/pnpm.cjs 等）
# 取舍：不带 dist/node_modules（实测安装流程不依赖它，省 9MB）；不带 *.node
#      （本项目 payload 红线=不带原生模块，且 pnpm 只提供 darwin/win32 的）。
if [ -d "$H/pnpm" ]; then
  rm -rf "$P/staging/pnpm"
  cp -r "$H/pnpm" "$P/staging/pnpm"
  cat > "$P/staging/bin/pnpm" <<'PNPMEOF'
#!/system/bin/sh
# DSH 内置 pnpm 包装脚本（Android 适配）
#  · 不能用 #!/usr/bin/env node —— Android 没有 /usr/bin/env
#  · node 优先走 PATH（App 启动引擎时已把 payload/runtime/bin 放进 PATH），兜底按自身位置推导
#  · 默认 copy 导入：app 私有目录（SELinux）与 FUSE 外部存储都拒绝硬链接，pnpm 默认 hardlink 会失败
SELF="$0"
case "$SELF" in
  */*) ;;
  *) SELF=$(command -v pnpm 2>/dev/null) ;;
esac
DIR=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
NODE=$(command -v node 2>/dev/null)
[ -x "$NODE" ] || NODE="$DIR/../runtime/bin/node"
if [ -z "$DIR" ] || [ ! -f "$DIR/../pnpm/bin/pnpm.cjs" ]; then
  echo "dsh: 内置 pnpm 缺失（$DIR/../pnpm/bin/pnpm.cjs）" >&2
  exit 127
fi
exec "$NODE" "$DIR/../pnpm/bin/pnpm.cjs" --config.package-import-method=copy "$@"
PNPMEOF
  chmod +x "$P/staging/bin/pnpm"
  echo "  内置 pnpm: bin/pnpm + pnpm/ ($(du -sh "$P/staging/pnpm" | cut -f1))"
else
  echo "  !! 未找到 pnpm/（插件管理「添加插件」将不可用）"
fi

# 内置 git（v1.15.5）：插件管理的「添加插件」支持 GitHub 地址（git 形态的 spec 会先 git ls-remote 探活），
# AI 自己也能用 git。payload 原本不带 git → 与 pnpm 同因（子进程找不到命令）。
#   payload/bin/git                  ← 主程序（在引擎 PATH 上；git 还要靠 PATH 里的 git 拉起远程助手）
#   payload/git/libexec/git-core/    ← git-remote-https / git-remote-http（独立二进制，非内建）
#   payload/git/templates/           ← 仓库模板（配 GIT_TEMPLATE_DIR）
# 取舍：不打包 libexec/git-core 里那 146 个与主程序同尺寸的硬链接副本（git-add/git-branch/… 多为内建，
#      由主程序在进程内处理）；不带 less（分页器，用 GIT_PAGER=cat 代替）。
#      依赖库 libiconv.so / libcharset.so 走 runtime/lib（已在 LD_LIBRARY_PATH 上）。
if [ -d "$H/git" ]; then
  rm -rf "$P/staging/git"
  mkdir -p "$P/staging/git/libexec/git-core"
  cp -L "$H/git/bin/git" "$P/staging/bin/git"
  cp -L "$H/git/libexec/git-core/git-remote-https" "$P/staging/git/libexec/git-core/"
  cp -L "$H/git/libexec/git-core/git-remote-http"  "$P/staging/git/libexec/git-core/"
  cp -r "$H/git/templates" "$P/staging/git/templates"
  chmod +x "$P/staging/bin/git" "$P/staging/git/libexec/git-core/"*
  echo "  内置 git: bin/git + git/ ($(du -sh "$P/staging/git" | cut -f1))"
else
  echo "  !! 未找到 git/（「添加插件」的 GitHub 地址输入与 AI 的 git 将不可用）"
fi

# 内置 Python（v1.16.0）：AI 常要跑脚本做数据处理/解析，payload 原本完全没有 python。
# 走项目既有老路（rg / curl / git / pnpm 都是这么来的）：Termux aarch64 deb 解包。
#   payload/bin/python3  ← wrapper（payload/bin 在引擎 PATH 上，AI 直接 python3 就能用）
#   payload/python/      ← 本体（bin/python3.14 + lib/python3.14 标准库 + lib-dynload）
# 依赖库统一走 runtime/lib（已在 LD_LIBRARY_PATH 上），本版新增 13 个 .so 及其 soname 实体名：
#   libpython3.14 / libandroid-support / libandroid-posix-semaphore / libbz2 / libcrypt /
#   libexpat / libgdbm(+compat) / liblzma / libncursesw / libpanelw / libreadline / libzstd
#   （libffi / libsqlite3 / libssl / libcrypto / libz / libc++_shared 早已随 node 带入，复用）
# 取舍：不带 include/（C 头）与 pkgconfig —— 只有现场编译 C 扩展才需要；
#      PYTHONHOME **不用设**：python 按 argv0 自推 prefix=<payload>/python（真机实测通过）。
if [ -d "$H/python" ]; then
  rm -rf "$P/staging/python"
  cp -r "$H/python" "$P/staging/python"
  cat > "$P/staging/bin/python3" <<'PYEOF'
#!/system/bin/sh
# DSH 内置 Python 包装脚本
#  · 不能用 #!/usr/bin/env python3 —— Android 没有 /usr/bin/env
#  · LD_LIBRARY_PATH 兜底：正常由 App 启动引擎时设好，这里防手工执行时缺库
SELF="$0"
case "$SELF" in
  */*) ;;
  *) SELF=$(command -v python3 2>/dev/null) ;;
esac
DIR=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
[ -n "$LD_LIBRARY_PATH" ] || { LD_LIBRARY_PATH="$DIR/../runtime/lib"; export LD_LIBRARY_PATH; }
if [ -z "$DIR" ] || [ ! -x "$DIR/../python/bin/python3.14" ]; then
  echo "dsh: 内置 python 缺失（$DIR/../python/bin/python3.14）" >&2
  exit 127
fi
exec "$DIR/../python/bin/python3.14" "$@"
PYEOF
  chmod +x "$P/staging/bin/python3"
  cp "$P/staging/bin/python3" "$P/staging/bin/python"
  chmod +x "$P/staging/bin/python"
  cat > "$P/staging/bin/pip" <<'PIPEOF'
#!/system/bin/sh
# DSH 内置 pip 包装脚本（与 bin/python3 同源，只换 -m 参数）
SELF="$0"
case "$SELF" in
  */*) ;;
  *) SELF=$(command -v pip 2>/dev/null) ;;
esac
DIR=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
[ -n "$LD_LIBRARY_PATH" ] || { LD_LIBRARY_PATH="$DIR/../runtime/lib"; export LD_LIBRARY_PATH; }
if [ -z "$DIR" ] || [ ! -x "$DIR/../python/bin/python3.14" ]; then
  echo "dsh: 内置 python 缺失（$DIR/../python/bin/python3.14）" >&2
  exit 127
fi
exec "$DIR/../python/bin/python3.14" -m pip "$@"
PIPEOF
  chmod +x "$P/staging/bin/pip"
  cp "$P/staging/bin/pip" "$P/staging/bin/pip3"
  chmod +x "$P/staging/bin/pip3"
  echo "  内置 python: bin/python3 + python/ ($(du -sh "$P/staging/python" | cut -f1))"
else
  echo "  !! 未找到 python/（AI 的 python / python3 将不可用）"
fi

# 内置 npm（v1.16.0）：AI 需要自己装 node 包。payload **已有 node v26.4.0**（引擎就跑在它上面，
# 且 runtime/bin 在引擎 PATH 上，AI 本就能直接 node xxx.js），但 Termux 的 nodejs 包不含 npm
# （npm 是单列的另一个 deb），所以「装 node 包」这条链是断的。
#   payload/bin/npm  ← wrapper → node + payload/npm/bin/npm-cli.js
#   payload/bin/npx  ← wrapper → node + payload/npm/bin/npx-cli.js
#   payload/npm/     ← npm 本体（bin/ lib/ node_modules/ package.json …）
# 取舍：裁掉 docs/（2.4M）与 man/（466K）—— 纯文档，运行时用不到，16M → 13M。
#      全局安装落点由 HOME 决定（App 里 HOME = filesDir，可写，无需额外配置）。
if [ -d "$H/npm" ]; then
  rm -rf "$P/staging/npm"
  cp -r "$H/npm" "$P/staging/npm"
  cat > "$P/staging/bin/npm" <<'NPMEOF'
#!/system/bin/sh
# DSH 内置 npm 包装脚本
#  · 不能用 #!/usr/bin/env node —— Android 没有 /usr/bin/env
#  · node 优先走 PATH（App 启动引擎时已把 payload/runtime/bin 放进 PATH），兜底按自身位置推导
SELF="$0"
case "$SELF" in
  */*) ;;
  *) SELF=$(command -v npm 2>/dev/null) ;;
esac
DIR=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
NODE=$(command -v node 2>/dev/null)
[ -x "$NODE" ] || NODE="$DIR/../runtime/bin/node"
if [ -z "$DIR" ] || [ ! -f "$DIR/../npm/bin/npm-cli.js" ]; then
  echo "dsh: 内置 npm 缺失（$DIR/../npm/bin/npm-cli.js）" >&2
  exit 127
fi
#  · 全局安装落点改到 $HOME/.npm-global：默认前缀是 <payload>/runtime（payload 内，
#    升级会被覆盖，且未必可写）；HOME = App filesDir，可写且跨版本升级保留。
[ -n "$HOME" ] && { NPM_CONFIG_PREFIX="$HOME/.npm-global"; export NPM_CONFIG_PREFIX; }
exec "$NODE" "$DIR/../npm/bin/npm-cli.js" "$@"
NPMEOF
  chmod +x "$P/staging/bin/npm"
  cat > "$P/staging/bin/npx" <<'NPXEOF'
#!/system/bin/sh
# DSH 内置 npx 包装脚本（同 npm，只换入口）
SELF="$0"
case "$SELF" in
  */*) ;;
  *) SELF=$(command -v npx 2>/dev/null) ;;
esac
DIR=$(cd "$(dirname "$SELF")" 2>/dev/null && pwd)
NODE=$(command -v node 2>/dev/null)
[ -x "$NODE" ] || NODE="$DIR/../runtime/bin/node"
if [ -z "$DIR" ] || [ ! -f "$DIR/../npm/bin/npx-cli.js" ]; then
  echo "dsh: 内置 npx 缺失（$DIR/../npm/bin/npx-cli.js）" >&2
  exit 127
fi
exec "$NODE" "$DIR/../npm/bin/npx-cli.js" "$@"
NPXEOF
  chmod +x "$P/staging/bin/npx"
  echo "  内置 npm: bin/npm + bin/npx + npm/ ($(du -sh "$P/staging/npm" | cut -f1))"
else
  echo "  !! 未找到 npm/（AI 的 npm / npx 将不可用）"
fi

# ============================================================================
# 本仓库自带的 payload 附加件（本版）：payload-extra/ + config/mirrors.env
#   · bin/mirror-get       —— 设备侧多源取仓库文件（失败显式；镜像顺序见 mirrors.env）
#   · bin/mirrors.env      —— 镜像清单随包一份（设备端可读、可改；仓库里的是单一真源）
#   · dshhome/.npmrc       —— 引擎 HOME 的 npm 默认（国内 registry + copy 导入 + 关 audit/fund）
# 说明：payload-extra/ 里的文件**不覆盖**设备上已有同名文件（App 侧按"缺才补"同步），
#       因此用户自己改过的 .npmrc / mirrors.env 不会被构建产物冲掉。
# ============================================================================
PE="$P/../payload-extra"
if [ -d "$PE" ]; then
  if [ -d "$PE/bin" ]; then
    for _f in "$PE"/bin/*; do
      [ -f "$_f" ] || continue
      cp -f "$_f" "$P/staging/bin/$(basename "$_f")"
      chmod 755 "$P/staging/bin/$(basename "$_f")"
    done
  fi
  if [ -d "$PE/dshhome" ]; then
    mkdir -p "$P/staging/dshhome"
    for _f in "$PE"/dshhome/* "$PE"/dshhome/.[!.]*; do
      [ -f "$_f" ] || continue
      cp -f "$_f" "$P/staging/dshhome/$(basename "$_f")"
    done
  fi
fi
# 镜像清单：仓库里的 config/mirrors.env 是单一真源，随包复制到 bin/ 供 mirror-get 读取
if [ -f "$P/../config/mirrors.env" ]; then
  cp -f "$P/../config/mirrors.env" "$P/staging/bin/mirrors.env"
else
  echo "  !! 缺 config/mirrors.env（mirror-get 会退回内置默认序列）"
fi
# 自检：两件必须真的进包，且可执行
[ -f "$P/staging/bin/mirror-get" ] || { echo "!! payload-extra/bin/mirror-get 没进 staging"; exit 1; }
[ -x "$P/staging/bin/mirror-get" ] || { echo "!! staging/bin/mirror-get 没有执行位"; exit 1; }
[ -f "$P/staging/bin/mirrors.env" ] || { echo "!! staging/bin/mirrors.env 没进 staging"; exit 1; }
echo "  payload 附加件: bin/mirror-get + bin/mirrors.env$([ -f "$P/staging/dshhome/.npmrc" ] && echo ' + dshhome/.npmrc')"

# Shizuku 运行时（rish dex）：独立放 assets 供权限界面检测，同时放 payload 供 DSH 插件调用
cp "$H/rish/rish_shizuku.dex" "$P/assets/rish_shizuku.dex"
mkdir -p "$P/staging/rish"
cp "$H/rish/rish_shizuku.dex" "$P/staging/rish/rish_shizuku.dex"
chmod 644 "$P/staging/rish/rish_shizuku.dex"

# ============================================================================
# 变体构建（B11）：把 src/ 与 AndroidManifest.xml 生成为变体专属副本。
#   · Java 包名 = 变体 appId（aapt 生成的 R.java 也落在该包下，故必须整体搬包）
#   · 生成 BuildVariant.java：端口 / 外部目录 / appId 常量，供壳与 vscreen 核心引用
#   · manifest：package / provider authorities / 版本后缀 / 显示名 一并替换
# ⚠ 不要手改 out/ 下的产物；要改变体请改 android-app/variants.sh。
# ============================================================================
SRC_STAGE="$P/out/src"
MANIFEST="$P/out/manifest/AndroidManifest.xml"
rm -rf "$P/out/src" "$P/out/manifest"
mkdir -p "$SRC_STAGE" "$P/out/manifest"
find "$P/src" -name '*.java' > "$P/out/srcfiles.txt"
while IFS= read -r f; do
  rel="${f#$P/src/}"                       # com/deepseek/harness/MainActivity.java
  sub="${rel#com/deepseek/harness/}"       # MainActivity.java / vscreen/Main.java
  dest="$SRC_STAGE/$V_PKG_PATH/$sub"
  mkdir -p "$(dirname "$dest")"
  sed -e "s|^package com\.deepseek\.harness|package $V_APP_ID|" \
      -e "s|^import com\.deepseek\.harness\.|import $V_APP_ID.|" \
      "$f" > "$dest"
done < "$P/out/srcfiles.txt"
cat > "$SRC_STAGE/$V_PKG_PATH/BuildVariant.java" <<EOF
package $V_APP_ID;

/** 构建期生成：变体常量。真源 = android-app/variants.sh，请勿手改本文件。 */
public final class BuildVariant {
    public static final String VARIANT = "$DSH_VARIANT";
    public static final String APP_ID = "$V_APP_ID";
    public static final String EXT_DIR_NAME = "$V_EXT_DIR";
    public static final int ENGINE_PORT = $V_PORT;
    public static final int NOTIFY_PORT = $V_NOTIFY_PORT;
    public static final int VS_BRIDGE_PORT = $V_VS_BRIDGE_PORT;
    public static final int VS_CORE_PORT = $V_VS_CORE_PORT;
    // 同内核快速升级也必须覆盖补丁和所有随包插件。直接从参与打包的目录生成。
    static final String[] PATCH_PREFIXES = {
$({ for dir in "$CHANGES"/@deepseek-ai/* "$OVERLAY_LIB"/node_modules/@deepseek-ai/* "$P"/../plugins/dsh-tool-*; do
    [ -d "$dir" ] && printf '        "dshroot/lib/node_modules/@deepseek-ai/%s/",\n' "${dir##*/}"
  done
  for dir in "$CHANGES"/* "$OVERLAY_LIB"/node_modules/*; do
    case "${dir##*/}" in @*) continue ;; esac
    printf '        "dshroot/lib/node_modules/%s/",\n' "${dir##*/}"
  done; } | LC_ALL=C sort -u)
    };
    private BuildVariant() {}
}
EOF
sed -e "s|package=\"com\.deepseek\.harness\"|package=\"$V_APP_ID\"|" \
    -e "s|android:authorities=\"com\.deepseek\.harness\.|android:authorities=\"$V_APP_ID.|g" \
    -e "s|android:versionName=\"\([^\"]*\)\"|android:versionName=\"\1$V_SUFFIX\"|" \
    "$P/AndroidManifest.xml" > "$MANIFEST"
sed -i "s|android:label=\"@string/app_name\"|android:label=\"$V_LABEL\"|" "$MANIFEST"
sed -i "s|android:label=\"DeepSeek Harness 屏幕助手\"|android:label=\"$V_LABEL 屏幕助手\"|" "$MANIFEST"
# 自检：替换必须真的发生（否则会静默产出"包名没变"的包，两个变体互相覆盖）
grep -q "package=\"$V_APP_ID\"" "$MANIFEST" || { echo "!! manifest package 未替换为 $V_APP_ID"; exit 1; }
grep -q "authorities=\"$V_APP_ID.shizuku\"" "$MANIFEST" || { echo "!! manifest shizuku authority 未替换"; exit 1; }
grep -q "authorities=\"$V_APP_ID.logshare\"" "$MANIFEST" || { echo "!! manifest logshare authority 未替换"; exit 1; }
grep -q "^package $V_APP_ID;" "$SRC_STAGE/$V_PKG_PATH/MainActivity.java" || { echo "!! Java package 未替换"; exit 1; }
echo "  变体: $DSH_VARIANT（appId=$V_APP_ID 引擎=$V_PORT 通知=$V_NOTIFY_PORT vscreen=$V_VS_BRIDGE_PORT/$V_VS_CORE_PORT 外部目录=$V_EXT_DIR）"

# ============================================================================
# 外观（DSH_LOOK）：cartoon（默认）| original（上游原版形象）
#   · cartoon  —— 桌面图标 @mipmap/ic_launcher（头像特写自适应图标，见 tools/gen-icons.py）
#                 悬浮窗 @drawable/overlay_avatar（全身立绘）
#   · original —— 桌面图标 @drawable/ic_launcher（品牌蓝方块 + 白鲸鱼，**与上游官方 APK 的
#                 application: icon='res/drawable/ic_launcher.xml' 逐字节同源**）
#                 悬浮窗 @drawable/ic_whale_black（上游 OverlayService 用的那只鲸鱼）
#   实现方式：只换"资源指向"，不动代码 —— 代码引用 R.drawable.overlay_look，
#   本段把 res/ 复制到 out/res/ 并用另一份 look.xml 覆盖别名；桌面图标改 manifest 一行。
#   两者包名/签名完全相同，装原版包会**覆盖**卡通包（这正是"换一套形象"的预期行为）。
# ============================================================================
DSH_LOOK="${DSH_LOOK:-cartoon}"
RES_DIR="$P/res"
case "$DSH_LOOK" in
  cartoon)
    echo "  外观: cartoon（桌面图标=@mipmap/ic_launcher 头像；悬浮窗=overlay_avatar 立绘）"
    ;;
  original)
    RES_DIR="$P/out/res"
    rm -rf "$RES_DIR"; cp -r "$P/res" "$RES_DIR"
    cat > "$RES_DIR/values/look.xml" <<'LOOKEOF'
<?xml version="1.0" encoding="utf-8"?>
<!-- 构建期生成（DSH_LOOK=original）：原版形象 —— 悬浮窗用上游那只鲸鱼。 -->
<resources>
    <item name="overlay_look" type="drawable">@drawable/ic_whale_black</item>
</resources>
LOOKEOF
    sed -i 's|android:icon="@mipmap/ic_launcher"|android:icon="@drawable/ic_launcher"|' "$MANIFEST"
    grep -q 'android:icon="@drawable/ic_launcher"' "$MANIFEST" \
      || { echo "!! 原版外观：manifest 的 android:icon 未替换成 @drawable/ic_launcher"; exit 1; }
    grep -q 'ic_whale_black' "$RES_DIR/values/look.xml" \
      || { echo "!! 原版外观：look.xml 未写成 ic_whale_black"; exit 1; }
    echo "  外观: original（桌面图标=@drawable/ic_launcher 蓝鲸鱼；悬浮窗=ic_whale_black 鲸鱼）"
    ;;
  *)
    echo "!! 未知 DSH_LOOK=$DSH_LOOK（只支持 cartoon | original）"; exit 1 ;;
esac

# v1.9 虚拟屏服务 jar（VirtualScreenServer）：独立于 App classes，供 app_process 特权加载。
# app_process -Djava.class.path 必须指向含 *.dex 的 jar（裸 dex 会报 Unsupported class loader）。
# 单独 javac 编译 src/.../vscreen/ 源码 → d8 成 classes.dex → jar 打包 → 放 assets（App 提取后传给引擎）
echo "== vscreen jar =="
VSC_SRC="$SRC_STAGE/$V_PKG_PATH/vscreen"
mkdir -p "$P/out/vsc-classes" "$P/out/vsc-dex"
if ls "$VSC_SRC"/*.java >/dev/null 2>&1; then
  if "$JAVA/javac" -source 1.8 -target 1.8 -bootclasspath "$AJ" -d "$P/out/vsc-classes" "$VSC_SRC"/*.java "$SRC_STAGE/$V_PKG_PATH/BuildVariant.java" >"$P/out/vsc-javac.log" 2>&1; then
    ( cd "$P/out/vsc-classes" && "$D8" --release --lib "$AJ" --min-api 24 --output "$P/out/vsc-dex" $(find . -name '*.class' | sed 's|^\./||') ) 2>/tmp/vsc-d8.log || ( echo "  d8 retry"; cd "$P/out/vsc-classes" && find . -name '*.class' > "$P/out/vsc.rsp" && "$D8" --release --lib "$AJ" --min-api 24 --output "$P/out/vsc-dex" @"$P/out/vsc.rsp" 2>/tmp/vsc-d8b.log )
    if [ -f "$P/out/vsc-dex/classes.dex" ]; then
      # 用 jar 把 classes.dex 打成 jar（app_process 认含 dex 的 jar）
      ( cd "$P/out/vsc-dex" && "$JAVA/jar" cf "$P/assets/vscreen_shizuku.jar" classes.dex )
      echo "  vscreen_shizuku.jar: $(stat -c%s "$P/assets/vscreen_shizuku.jar") bytes"
      # v1.18.0：随包分发 jar 的 SHA-256 —— App 侧据此校验共享存储上的 jar 没被替换
      # （若缺失，App 会拒绝启动虚拟屏核心，见 VsreenBridgeService.expectedJarSha256）
      ( cd "$P/assets" && sha256sum vscreen_shizuku.jar | awk '{print $1}' > vscreen_jar_sha256.txt )
      echo "  vscreen_jar_sha256.txt: $(cat "$P/assets/vscreen_jar_sha256.txt")"
    else
      echo "  !! vscreen dex 生成失败（d8）"
    fi
  else
    echo "  !! vscreen javac 失败，日志：$P/out/vsc-javac.log"
    tail -10 "$P/out/vsc-javac.log"
  fi
else
  echo "  (无 vscreen 源码，跳过)"
fi
# v1.18.0 硬闸门：jar 与它的 SHA-256 必须同时存在，否则装机后虚拟屏会被拒绝启动
[ -f "$P/assets/vscreen_shizuku.jar" ] || { echo "!! assets/vscreen_shizuku.jar 缺失，中止构建"; exit 1; }
[ -f "$P/assets/vscreen_jar_sha256.txt" ] || { echo "!! assets/vscreen_jar_sha256.txt 缺失，中止构建"; exit 1; }

# 移动端适配资源：随 APK 打包，MainActivity 注入 WebView（不依赖服务器 dist）
cp "$P/../mobile-patch/mobile.css" "$P/assets/mobile.css"
cp "$P/../mobile-patch/mobile.js" "$P/assets/mobile.js"

# 控制台主题包四件套（v1.17.4）：规范 THEME-PACK-SPEC.md / console.schema.json / 示例 / 离线校验器。
# 随 APK 分发（assets/console-theme/），App 首次运行解到 /sdcard/<包名目录>/console/，
# 让跑在设备上的 AI 与用户都能直接读到（不必联网）。源目录 <仓库根>/console-theme/。
# ⚠ 四份源码各一份，改一处要同步四份（与 mobile.css 同理）。
CT_SRC="$P/../console-theme"
if [ -d "$CT_SRC" ]; then
  mkdir -p "$P/assets/console-theme"
  cp "$CT_SRC/THEME-PACK-SPEC.md" "$CT_SRC/console.schema.json" "$CT_SRC/console.example.json" "$CT_SRC/theme_pack_check.py" "$P/assets/console-theme/"
  for _ct in THEME-PACK-SPEC.md console.schema.json console.example.json theme_pack_check.py; do
    [ -f "$P/assets/console-theme/$_ct" ] || { echo "!! assets/console-theme/$_ct 缺失"; exit 1; }
  done
  echo "  控制台主题规范: assets/console-theme/（4 个文件）"
else
  echo "  !! 未找到 console-theme/（主题页的规范与自检入口将不可用）"; exit 1
fi

# 设备端技能（D1）：仓库 skills/<name>/SKILL.md → assets/skills/，App 启动时落到
# <filesDir>/.agents/skills/（引擎默认扫描的用户技能根，见 dsh-skill-filesystem）。
# 放这里而不是 payload：payload 会被解压/同步重写，filesDir 不会。
SK_SRC="$P/../skills"
if [ -d "$SK_SRC" ]; then
  rm -rf "$P/assets/skills"
  mkdir -p "$P/assets/skills"
  cp -r "$SK_SRC/." "$P/assets/skills/"
  _sk_n=$(ls -1 "$P/assets/skills" | wc -l | tr -d ' ')
  [ "$_sk_n" -gt 0 ] || { echo "!! assets/skills 为空"; exit 1; }
  echo "  设备端技能: assets/skills/（$_sk_n 个）"
else
  echo "  !! 未找到 skills/（内置技能将不可用）"; exit 1
fi

# profile 脚手架（dshhome）：来源 = arm64 运行时资产里的 `.dsh/`（tools/fetch-runtime.sh 解到 $H）
cp "$P/../config/cordis.patch.yml" "$P/staging/dshhome/"
cp "$H/.dsh/profiles/web/cordis.patch.yml" "$P/staging/dshhome/profiles/web/"
cp "$H/.dsh/profiles/web/cordis.yml" "$P/staging/dshhome/profiles/web/"
cp "$H/.dsh/profiles/web/package.json" "$P/staging/dshhome/profiles/web/"
cp "$H/.dsh/profiles/web/pnpm-workspace.yaml" "$P/staging/dshhome/profiles/web/"
cp "$H/.dsh/settings.yaml" "$P/staging/dshhome/" 2>/dev/null   || cp "$H/.dsh/settings.yaml.imported" "$P/staging/dshhome/settings.yaml"   || { echo "!! 找不到 .dsh/settings.yaml（也没有 settings.yaml.imported），中止"; exit 1; }

# 安全检查：payload 里绝不能出现 API Key 或凭证文件
if grep -rqE "sk-[A-Za-z0-9]{20,}" "$P/staging" 2>/dev/null; then
  echo "!! 检测到 API Key 混入 payload，中止"; exit 1
fi
if [ -e "$P/staging/dshhome/.credentials.yaml" ]; then
  echo "!! 检测到 .credentials.yaml，中止"; exit 1
fi

# ndk_translation resolves argv[0] relative to cwd, even when Bash found the
# binary via PATH. A native Android shell passes the absolute path to exec.
if [ -n "$DSH_X64_BARE_LIBS" ]; then
  mkdir -p "$P/staging/bin/emu"
  for tool in bin/bash bin/git runtime/bin/node runtime/bin/rg runtime/bin/curl; do
    [ -f "$P/staging/$tool" ] || { echo "!! 模拟器命令缺失 $tool"; exit 1; }
    printf '#!/system/bin/sh\nexec "${0%%/*}/../../%s" "$@"\n' "$tool" > "$P/staging/bin/emu/${tool##*/}"
  done
fi

echo "--- payload 各部分大小 ---"
du -sh "$P/staging/runtime" "$P/staging/dshroot" "$P/staging/dshhome" "$P/staging/bin"

# ── 本版：内置 node 的 child_process 默认 shell ────────────────────────────────
# Termux 构建的 node 把 Android 分支的默认 shell 写死成 /data/data/com.termux/files/usr/bin/sh
# （明文嵌在二进制里的 JS 源码）→ 非 Termux 设备上任何 execSync 都报 ENOENT，且环境变量救不了。
# 用等长字节替换改成 /system/bin/sh（tools/patch-node-shell.py，补成 JS 注释保持源码合法）。
_NODE_BIN="$P/staging/runtime/bin/node"
if [ -f "$_NODE_BIN" ]; then
  "$PY_BIN" "$P/../tools/patch-node-shell.py" "$_NODE_BIN" 2>&1 | sed 's/^/  /' || true
  if "$PY_BIN" "$P/../tools/patch-node-shell.py" "$_NODE_BIN" --check >/dev/null 2>&1; then
    echo "  node child_process 默认 shell 已指向 /system/bin/sh ✓"
  else
    echo "  !! node 的 Termux shell 未替换（child_process 仍会 ENOENT）—— 复核 node 版本"
    exit 1
  fi
fi

# 本版：Termux 包的脚本 shebang 指向 **Termux 前缀**（设备上不存在）→ 机械改写为 /system/bin/sh。
# 实测（安卓 agent 报告）：dx / dx-merge / ecj / ecj-24 / egrep / fgrep / xz* / *-config 等
# 十几个脚本因此报 "No such file or directory：/data/data/com.termux/files/usr/bin/sh"。
# ⚠ 放在**打包前**、且**不按执行位过滤**：这些文件在 Windows 上解出来没有 x 位（-a---），
#   而且有些是本文件后面才写进 staging 的 —— 早做 + 过滤权限会漏（实测漏了 dx/ecj/pcre2-config）。
_sb_fixed=0
while IFS= read -r _f; do
  if head -c 120 "$_f" 2>/dev/null | grep -q '^#!/data/data/com.termux/files/usr'; then
    sed -i '1s|^#!/data/data/com.termux/files/usr/[^[:space:]]*|#!/system/bin/sh|' "$_f"
    _sb_fixed=$((_sb_fixed + 1))
  fi
done < <(find "$P/staging/runtime" -type f -size -200k 2>/dev/null)
echo "  Termux shebang 改写：$_sb_fixed 个（改指 /system/bin/sh）"
_sb_left="$(find "$P/staging/runtime" -type f -size -200k 2>/dev/null \
  | while IFS= read -r _f; do
      head -c 120 "$_f" 2>/dev/null | grep -q '^#!/data/data/com.termux/files/usr' && echo "$_f"
    done | head -3)"
[ -z "$_sb_left" ] || { echo "!! 仍有 Termux shebang："; printf '%s\n' "$_sb_left"; exit 1; }

# 本版（续）：脚本体里**写死的 Termux 前缀**同样要改。实测（安卓 agent 报告）：
#   · runtime/bin/dx / dx-merge：`-cp /data/data/com.termux/files/usr/share/dex/dx.jar`
#   · runtime/bin/*-config：`prefix=/data/data/com.termux/files/usr`
# 这些路径在设备上不存在（我们的运行时在 <files>/payload/runtime）。只改 runtime/bin 下的小文本文件，
# 不碰二进制、不动 node 的编译期字符串（node 的 OPENSSLDIR 由 App 注入 OPENSSL_CONF 兜着）。
_prefix_fixed=0
_dst_prefix="/data/user/0/$V_APP_ID/files/payload/runtime"
while IFS= read -r _f; do
  head -c 200 "$_f" 2>/dev/null | LC_ALL=C grep -q '[^[:print:][:space:]]' && continue   # 含不可打印字符 → 跳过（二进制）
  if grep -q '/data/data/com\.termux/files/usr' "$_f" 2>/dev/null; then
    sed -i "s|/data/data/com\.termux/files/usr|$_dst_prefix|g" "$_f"
    _prefix_fixed=$((_prefix_fixed + 1))
  fi
done < <(find "$P/staging/runtime/bin" -type f -size -64k 2>/dev/null)
echo "  Termux 前缀改写：$_prefix_fixed 个（改指 $_dst_prefix）"

# ============================================================================
# 本版（续）：重写 ecj / dx 的包装脚本 —— 设备内 Java 工具链**不需要 JDK**
#
# 安卓 agent 实测报告给了两层根因与可用药方（他端到端跑通了 Hello.java → .class → classes.dex）：
#   ① Termux 原来那两个脚本调 `dalvikvm -cp …/share/dex/ecj.jar` —— 而现代 Android **删掉了
#      dalvikvm**（只有 `app_process`），于是 `ecj: dalvikvm: inaccessible or not found`；
#   ② 就算换成 app_process，ART 还会**静默 SIGABRT(exit 134)**：因为 jar 是可写的（0600），
#      而 ART 拒载可写 dex —— apksigner 的 classes.dex 早就踩过同一个坑（那边是 chmod 444）。
# 所以这里生成与 apksigner 同构的包装：CLASSPATH=<jar> + 干净环境 + 先 chmod 444。
# ============================================================================
_gen_chain_wrapper() {   # $1=文件名 $2=主类 $3=jar 相对 runtime 的路径
  cat > "$P/staging/runtime/bin/$1" <<WRAP_EOF
#!/system/bin/sh
# 设备内 $1（Termux 分发，许可见 share/doc/*/COPYING*）—— 不需要 JDK：app_process + 预置 jar。
# 实测坑：① 现代 Android 没有 dalvikvm（只有 app_process）；② ART 拒载**可写** dex，
#         所以 jar 先 chmod 444，否则静默 SIGABRT(exit 134)。
RT="\$(CDPATH= cd -- "\$(dirname -- "\$0")/.." && pwd)"
JAR="\$RT/$3"
[ -f "\$JAR" ] || { echo "$1: 缺 \$JAR" >&2; exit 1; }
chmod 444 "\$JAR" 2>/dev/null || true
CLASSPATH="\$JAR" ANDROID_DATA=/data ANDROID_ROOT=/system \
  LD_LIBRARY_PATH=/system/lib64:/system/lib \
  exec app_process /system/bin $2 "\$@"
WRAP_EOF
  chmod 755 "$P/staging/runtime/bin/$1"
}
# ecj 专用：默认给 bootclasspath（不覆盖用户显式传的 -- 见下），其余与 dx 同构。
_gen_ecj_wrapper() {   # $1=文件名
  cat > "$P/staging/runtime/bin/$1" <<'WRAP_EOF'
#!/system/bin/sh
# 设备内 $1（Eclipse ecj 3.18，Termux 分发）—— **不需要 JDK**：app_process + 预置 jar。
# 实测坑：① 现代 Android 没有 dalvikvm（只有 app_process）；② ART 拒载**可写** dex → 先 chmod 444。
RT="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
JAR="$RT/share/dex/ecj.jar"
[ -f "$JAR" ] || { echo "ecj: 缺 $JAR" >&2; exit 1; }
chmod 444 "$JAR" 2>/dev/null || true
# 用户自己给了类路径就别再塞默认值；没给时用 payload 自带的 android.jar 当框架类路径，
# 否则 ecj 会报找不到 java.lang（它默认的源/目标比 Android 框架新）。
_d=1
for a in "$@"; do
  case "$a" in -bootclasspath|-cp|-classpath) _d=0 ;; esac
done
_def=""
if [ "$_d" = 1 ] && [ -f "$RT/share/java/android.jar" ]; then
  _def="-proc:none -7 -bootclasspath $RT/share/java/android.jar"
fi
CLASSPATH="$JAR" ANDROID_DATA=/data ANDROID_ROOT=/system \
  LD_LIBRARY_PATH=/system/lib64:/system/lib \
  exec app_process /system/bin org.eclipse.jdt.internal.compiler.batch.Main $_def "$@"
WRAP_EOF
  chmod 755 "$P/staging/runtime/bin/$1"
}
_gen_ecj_wrapper ecj
_gen_ecj_wrapper ecj-24
_gen_chain_wrapper dx       dx.dx.command.Main    share/dex/dx.jar
_gen_chain_wrapper dx-merge dx.dx.merge.DexMerger share/dex/dx.jar
for _w in ecj ecj-24 dx dx-merge; do
  _f="$P/staging/runtime/bin/$_w"
  grep -q 'app_process' "$_f" || { echo "!! $_w 包装脚本没写成 app_process"; exit 1; }
  # 注意：只查**非注释行** —— 我们的注释里就写着 dalvikvm 这个词（第一版自检因此误报）
  grep -v '^#' "$_f" | grep -q 'dalvikvm' && { echo "!! $_w 里仍引用 dalvikvm（非注释行）"; exit 1; }
  grep -q 'chmod 444' "$_f" || { echo "!! $_w 缺 chmod 444（ART 拒载可写 dex）"; exit 1; }
done
echo "  设备内 Java 链包装：ecj / ecj-24 / dx / dx-merge（app_process + jar 0444 + 干净环境）"
( cd "$P/staging" && jar cMf "$P/assets/payload.zip" . )
echo "payload.zip: $(du -sh "$P/assets/payload.zip" | cut -f1)"

# ============================================================================
# B9：payload 完整性清单（assets/payload_manifest.txt）
# 目的：把"静默不一致"变成可读数字 ——
#   · 打包期：tools/build-apk.sh 核对 entries/bytes 与 payload.zip 是否一致；
#   · 运行期：App 启动后核对 runtime/ 的 文件数 与 字节数（别名由 applyLinks 重建，
#     所以期望文件数 = 包内文件数 + LINKS.txt 条目数；**字节数不变**）。
#     历史上 ICU 被实体化成 3 份独立 inode 的静默膨胀，就是这一条能当场抓到的。
# 计数口径 = **payload.zip 里的条目**（= staging 树，不含本清单文件自身）。
# ============================================================================
if command -v sha256sum >/dev/null 2>&1; then
  _sha256() { sha256sum "$1" | awk '{print $1}'; }
elif command -v shasum >/dev/null 2>&1; then
  _sha256() { shasum -a 256 "$1" | awk '{print $1}'; }
else
  _sha256() { echo "none"; }
fi
_count() {  # $1=目录 → 文件行数
  find "$1" -type f 2>/dev/null | wc -l | tr -d ' '
}
# 字节数：用 stat -c %s（GNU coreutils 与 Android toybox 都支持），避免依赖 GNU find -printf
_sum_bytes() {
  find "$1" -type f -exec stat -c %s {} + 2>/dev/null | awk '{s+=$1} END {print s+0}'
}

_PAYLOAD_FILES=$(find "$P/staging" -type f | wc -l | tr -d ' ')
_PAYLOAD_BYTES=$(_sum_bytes "$P/staging")
_LINKS_N=$(awk 'NF {n++} END {print n+0}' "$P/staging/runtime/lib/LINKS.txt")
# 本版（W3）：bin 的别名同样由设备端重建，也要计入期望值（coreutils 的 100 个多调用别名 + awk 等）
_LINKS_BIN_N=$(awk 'NF {n++} END {print n+0}' "$P/staging/runtime/bin/LINKS.txt")
_LINKS_N=$((_LINKS_N + _LINKS_BIN_N))
# 每个目录算一行：files / bytes
_subtree_line() {  # $1=相对路径
  echo "subtree $1 files=$(_count "$P/staging/$1") bytes=$(_sum_bytes "$P/staging/$1")"
}
{
  echo "# dsh-payload-manifest v1"
  echo "# 计数口径：payload.zip 内的全部条目（= staging 树）；runtime/lib 的 soname 别名由 App 侧 applyLinks 重建"
  echo "variant=$DSH_VARIANT"
  echo "app_id=$V_APP_ID"
  echo "entries=$_PAYLOAD_FILES"
  echo "bytes=$_PAYLOAD_BYTES"
  echo "payload_zip_bytes=$(stat -c%s "$P/assets/payload.zip")"
  echo "payload_zip_sha256=$(_sha256 "$P/assets/payload.zip")"
  echo "links_expected=$_LINKS_N"
  _subtree_line runtime
  _subtree_line runtime/lib
  _subtree_line dshroot
  _subtree_line dshhome
  _subtree_line bin
  _subtree_line rish
} > "$P/assets/payload_manifest.txt"
echo "  payload 清单: entries=$_PAYLOAD_FILES bytes=$_PAYLOAD_BYTES links=$_LINKS_N"
grep -E '^subtree (runtime|runtime/lib) ' "$P/assets/payload_manifest.txt" | sed 's/^/    /'

echo "== 1/7 资源编译 (aapt) =="
mkdir -p "$P/out/gen" "$P/out/classes" "$P/out/dex"
aapt package -f -m -J "$P/out/gen" -M "$MANIFEST" -S "$RES_DIR" -I "$AJ"
R_JAVA="$P/out/gen/$V_PKG_PATH/R.java"
[ -f "$R_JAVA" ] || { echo "!! aapt 未生成 $R_JAVA（包名与 manifest 不一致？）"; find "$P/out/gen" -name 'R.java'; exit 1; }

echo "== 2/7 javac =="
# 解压 Shizuku API + provider + aidl 的 classes.jar 供编译和 dex
SHIZUKU_CLS="$P/out/shizuku-cls"
rm -rf "$SHIZUKU_CLS"; mkdir -p "$SHIZUKU_CLS"
for AAR in "$P/libs/shizuku-api.aar" "$P/libs/shizuku-provider.aar" "$P/libs/shizuku-aidl.aar"; do
  TMP="$P/out/$(basename "$AAR" .aar)"
  rm -rf "$TMP"; mkdir -p "$TMP"
  ( cd "$TMP" && "$JAVA/jar" xf "$AAR" classes.jar )
  ( cd "$SHIZUKU_CLS" && "$JAVA/jar" xf "$TMP/classes.jar" )
done
SHIZUKU_JARS="$P/out/shizuku-api/classes.jar${CP_SEP}$P/out/shizuku-provider/classes.jar${CP_SEP}$P/out/shizuku-aidl/classes.jar"
# Windows(Git Bash)：MSYS 不转换"分号分隔的 POSIX 路径列表"，javac 会整体当一条路径找不到 → 用 cygpath 转 Windows 路径
GEN_CP="$P/out/gen"
if [ "$CP_SEP" = ";" ] && command -v cygpath >/dev/null 2>&1; then
  GEN_CP="$(cygpath -w "$P/out/gen")"
  SHIZUKU_JARS="$(cygpath -w "$P/out/shizuku-api/classes.jar")${CP_SEP}$(cygpath -w "$P/out/shizuku-provider/classes.jar")${CP_SEP}$(cygpath -w "$P/out/shizuku-aidl/classes.jar")"
fi
# javac 必须成功：失败立即中止（曾因 javac 找不到而产出无 MainActivity 的坏 APK，安装即闪退）
# v48：vscreen 全量源码编入 APK（App 进程内嵌 Operit server，不再单独 jar 部署）
# 变体构建：源码来自 out/src（包名已改写为变体 appId），并额外编译生成的 BuildVariant.java
VSC_SRC="$SRC_STAGE/$V_PKG_PATH/vscreen"
JAVA_SRCS="$(find "$SRC_STAGE" -name '*.java')"
if ! "$JAVA/javac" -source 1.8 -target 1.8 -bootclasspath "$AJ" \
  -classpath "$GEN_CP${CP_SEP}$SHIZUKU_JARS" -d "$P/out/classes" \
  $JAVA_SRCS \
  "$R_JAVA" \
  >"$P/out/javac.log" 2>&1; then
  echo "!! javac 编译失败，日志：$P/out/javac.log"
  tail -20 "$P/out/javac.log"
  exit 1
fi
grep -v "bootstrap class path\|warning:\|RestrictTo\|Note:\|deprecat" "$P/out/javac.log" || true
NCLASS="$(find "$P/out/classes" -name '*.class' | wc -l)"
echo "  javac 完成，class 数：$NCLASS"
[ "$NCLASS" -gt 0 ] || { echo "!! javac 产物为空，中止构建"; exit 1; }

echo "== 3/7 d8 -> dex =="
# class 列表写入 response file（Windows 命令行 8191 字符限制，98+ 个绝对路径会超长）
CLS_RSP="$P/out/classes.rsp"
if [ "$CP_SEP" = ";" ] && command -v cygpath >/dev/null 2>&1; then
  { find "$P/out/classes" -name '*.class'; find "$SHIZUKU_CLS" -name '*.class'; } | cygpath -w -f - > "$CLS_RSP"
else
  { find "$P/out/classes" -name '*.class'; find "$SHIZUKU_CLS" -name '*.class'; } > "$CLS_RSP"
fi
"$D8" --release --lib "$AJ" --min-api 24 --output "$P/out/dex" @"$CLS_RSP" \
  || { echo "!! d8 失败"; exit 1; }
# 校验 dex 必须包含 MainActivity（防止再次产出安装即闪退的坏包）
if ! grep -aq "MainActivity" "$P/out/dex/classes.dex"; then
  echo "!! classes.dex 缺少 MainActivity，中止构建"; exit 1
fi
echo "  classes.dex 含 MainActivity，$(stat -c%s "$P/out/dex/classes.dex") bytes"

echo "== 4/7 aapt 打包 + assets =="
aapt package -f -M "$MANIFEST" -S "$RES_DIR" -I "$AJ" -A "$P/assets" -0 zip -F "$P/out/unsigned.apk"
( cd "$P/out/dex" && aapt add "$P/out/unsigned.apk" classes.dex )

echo "== 5/7 zipalign =="
zipalign -f 4 "$P/out/unsigned.apk" "$P/out/aligned.apk"

echo "== 6/7 签名 =="
[ -f "$KEY" ] || { echo "!! 缺少签名密钥 $KEY（release.jks 不入仓库，请自行准备；community 变体用 community.jks）"; exit 1; }
"$APKSIGNER" sign --ks "$KEY" --ks-pass "pass:${KEYSTORE_PASS:?请先 export KEYSTORE_PASS=签名密码}" --ks-key-alias "${KEYSTORE_ALIAS:-dsh}" --key-pass "pass:$KEYSTORE_PASS" \
  --out "$APK_OUT" "$P/out/aligned.apk"

echo "== 7/7 校验 =="
"$APKSIGNER" verify --print-certs "$APK_OUT"
aapt dump badging "$APK_OUT" | head -8
ls -la "$APK_OUT"
echo "BUILD OK [$DSH_VARIANT] -> $APK_OUT"
