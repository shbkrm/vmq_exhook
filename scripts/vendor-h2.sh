#!/usr/bin/env bash
# Copies the client side of https://github.com/benoitc/erlang_h2 into src/h2.
#
#   scripts/vendor-h2.sh PATH_TO_ERLANG_H2 VERSION
#
# VerneMQ comes with a version of h2 which depends on the release. Only one
# version of a module can be loaded, so the modules get names of their own.
set -euo pipefail

from=${1:?path to a checkout of erlang_h2} version=${2:?its version}
cd "$(dirname "$0")/.."
modules=(h2_connection h2_settings h2_frame h2_headers h2_hpack h2_closed_streams h2_error)
includes=(h2 h2_hpack_huffman)

rm -rf src/h2
mkdir src/h2
for m in "${modules[@]}"; do cp "$from/src/$m.erl" "src/h2/vmq_exhook_$m.erl"; done
for i in "${includes[@]}"; do cp "$from/include/$i.hrl" "src/h2/vmq_exhook_$i.hrl"; done
for m in "${modules[@]}"; do
  sed -i -E "s/\\b$m\\b/vmq_exhook_$m/g" src/h2/*.{erl,hrl}
done
sed -i -E 's/-include\("(h2[a-z_]*\.hrl)"\)/-include("vmq_exhook_\1")/' src/h2/*.erl

cat > src/h2/NOTICE <<EOF
The files in this directory are from erlang_h2 $version by Benoit Chesneau,
https://github.com/benoitc/erlang_h2, licensed under the Apache License 2.0.

They were changed by scripts/vendor-h2.sh: the modules were given the prefix
"vmq_exhook_". Only the ones which are needed for a client are included.
EOF
