#!/usr/bin/env bash
# Start an isolated, writable Google APIs x86_64 emulator and prepare ARM64 translation.
# bash tools/emu-start.sh DSH_API_35 --headless --apk .cache/out/x64.apk
# bash tools/emu-start.sh DSH_API_35 --no-libs
set -euo pipefail

REPO="$(cd "$(dirname "$0")/.." && pwd)"
SDK="${ANDROID_HOME:-${ANDROID_SDK_ROOT:-${LOCALAPPDATA:-$HOME}/Android/Sdk}}"
EMU="$SDK/emulator/emulator"
ADB="$SDK/platform-tools/adb"
case "$(uname -s)" in MINGW*|MSYS*|CYGWIN*) EMU="$EMU.exe"; ADB="$ADB.exe" ;; esac
[ -x "$EMU" ] && [ -x "$ADB" ] || { echo "请设置 ANDROID_HOME 并安装 emulator 和 platform-tools"; exit 1; }
avd=""
apk="$REPO/android-app/DeepSeekHarness-community-x64.apk"
port=5554
size=""
dpi=""
libs=1
extra=()
while [ "$#" -gt 0 ]; do
  case "$1" in
    --headless) extra+=(-no-window -no-audio) ;;
    --no-libs) libs=0 ;;
    --port) shift; port="${1:?}" ;;
    --apk) shift; apk="${1:?}" ;;
    --size) shift; size="${1:?}" ;;
    --dpi) shift; dpi="${1:?}" ;;
    --scale) shift; if [ "${1:?}" != none ]; then extra+=(-scale "$1"); fi ;;
    -*) echo "未知参数 $1"; exit 1 ;;
    *) [ -z "$avd" ] || { echo "只能指定一个 AVD"; exit 1; }; avd="$1" ;;
  esac
  shift
done
if [ -z "$avd" ]; then avd=$("$EMU" -list-avds | sed -n '1p' | tr -d '\r'); fi
[ -n "$avd" ] || { echo "请先创建 Google APIs x86_64 AVD"; exit 1; }
if [ "$libs" = 1 ] && [ ! -f "$apk" ]; then
  echo "缺少 $apk，请先构建，或用 --apk 指定安装包，或用 --no-libs 跳过补库"
  exit 1
fi
export ANDROID_SERIAL="emulator-$port"
if "$ADB" devices | grep -q "^$ANDROID_SERIAL[[:space:]]"; then
  echo "$ANDROID_SERIAL 已在运行，请换用 --port 指定其它偶数端口"
  exit 1
fi
mkdir -p "$REPO/.cache"
log="$REPO/.cache/emu-start-$port.log"
echo "启动 $avd ($ANDROID_SERIAL)，日志 $log"
nohup "$EMU" -avd "$avd" -port "$port" -writable-system -no-boot-anim -gpu software -feature -Vulkan -no-metrics -no-snapshot "${extra[@]}" >"$log" 2>&1 &
pid=$!
wait_boot() {
  for _ in {1..150}; do
    if ! kill -0 "$pid" 2>/dev/null; then tail -20 "$log"; exit 1; fi
    if [ "$("$ADB" shell getprop sys.boot_completed 2>/dev/null | tr -d '\r' || true)" = 1 ]; then return; fi
    sleep 2
  done
  echo "等待模拟器启动超时"; exit 1
}
wait_boot
"$ADB" root
"$ADB" wait-for-device
if [ "$("$ADB" shell getprop ro.boot.verifiedbootstate | tr -d '\r')" != orange ]; then
  echo "请确认使用支持 adb root 的 Google APIs 镜像"
fi
"$ADB" remount || true
writable() { "$ADB" shell 'touch /system/lib64/arm64/.dsh-wtest && rm /system/lib64/arm64/.dsh-wtest'; }
if ! writable; then
  "$ADB" disable-verity
  "$ADB" reboot
  sleep 3
  wait_boot
  "$ADB" root
  "$ADB" wait-for-device
  "$ADB" remount
  writable
fi
if [ "$libs" = 1 ]; then
  python3 "$REPO/tools/emu-arm64libs.py" --adb "$ADB" --apk "$apk"
fi
if [ -n "$size" ]; then "$ADB" shell wm size "$size"; fi
if [ -n "$dpi" ]; then "$ADB" shell wm density "$dpi"; fi
echo "就绪，安装命令 adb -s $ANDROID_SERIAL install -r $apk"
