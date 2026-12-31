#!/usr/bin/env bash
# 本地出包。可传自定义文件名前缀，不推送、不上传。
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(sed -n 's/.*android:versionName="\([^"]*\)".*/\1/p' android-app/AndroidManifest.xml)
: "${version:?AndroidManifest.xml 缺少 versionName}"
prefix="${1:-DeepSeekHarness-community-$version}"
out="$PWD/.cache/out"
mkdir -p "$out"

build() {
  local name="$prefix-$1" log=".cache/$prefix-$1.log"
  shift
  echo "构建 $name.apk"
  if ! bash tools/build-apk.sh "$@" --out "$out/$name.apk" >"$log" 2>&1; then
    tail -40 "$log" >&2
    exit 1
  fi
  (cd "$out" && sha256sum -c "$name.apk.sha256")
}

build x86_64 --emulator --no-emu-libs
build arm64
build arm64-original-look --original-look
echo "已校验 3 个 APK，输出目录 $out"
