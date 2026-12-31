#!/system/bin/sh
# 从源码目录向指定 dshroot/lib 应用 overlay，并注册 plugins/ 内的 Android 工具。
set -eu
HERE=$(cd "$(dirname "$0")" && pwd)
H="${DSH_DEV_HOME:-/data/user/0/com.deepseek.harness.community/files/payload}"
if [ -x "$H/runtime/bin/node" ]; then
  export LD_LIBRARY_PATH="$H/runtime/lib"
  NODE="$H/runtime/bin/node"
else
  NODE=node
fi
exec "$NODE" "$HERE/apply.mjs" "${1:-$H/dshroot/lib}"
