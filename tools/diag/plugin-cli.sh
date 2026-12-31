#!/system/bin/sh
# 使用随包运行时执行 CLI，保留调用者 UID。
P=/data/user/0/com.deepseek.harness.community/files/payload
export LD_LIBRARY_PATH=$P/runtime/lib
export PATH=$P/bin/emu:$P/bin:$P/runtime/bin:/system/bin:/system/xbin
export DSH_HOME=$P/dshhome
export DSH_BASH_PATH=$P/bin/bash
exec "$P/runtime/bin/node" --expose-internals "$P/dshroot/lib/node_modules/@deepseek-ai/dsh/lib/bin.js" "$@"
