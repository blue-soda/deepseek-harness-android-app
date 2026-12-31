#!/system/bin/sh
# 仅供已启动过 App 的可 root 测试模拟器。不会授予权限。
# adb push tools/emu-skip-setup.sh /data/local/tmp/skip_setup.sh
# adb shell su 0 sh /data/local/tmp/skip_setup.sh
set -eu
[ "$(getprop ro.kernel.qemu)" = 1 ] || { echo "仅可用于模拟器"; exit 1; }
pkg=com.deepseek.harness.community
file=/data/user/0/$pkg/shared_prefs/dsh_setup.xml
[ -f "$file" ] || { echo "请先启动一次 App"; exit 1; }
am force-stop "$pkg"
# 保留原文件的属主和 SELinux 标签。
xml=$(sed -e '/name="setup_done"/d' -e 's#</map>#    <boolean name="setup_done" value="true" />\n</map>#' "$file")
echo "$xml" | grep -q 'name="setup_done" value="true"' || { echo "偏好文件格式异常"; exit 1; }
printf '%s\n' "$xml" > "$file"
am start -a android.intent.action.MAIN -c android.intent.category.LAUNCHER -n "$pkg/.MainActivity"
