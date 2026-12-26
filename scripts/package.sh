#!/usr/bin/env bash
# Builds dist/vmq_exhook-VERSION.tar.gz
set -euo pipefail

cd "$(dirname "$0")/.."
version=$(sed -n 's/.*{vsn, "\(.*\)"}.*/\1/p' src/vmq_exhook.app.src)
"${REBAR3:-rebar3}" compile
rm -rf dist
mkdir -p dist/vmq_exhook/priv
cp -rL _build/default/lib/vmq_exhook/ebin dist/vmq_exhook/
cp priv/vmq_exhook.schema dist/vmq_exhook/priv/
cp LICENSE README.md dist/vmq_exhook/
mkdir dist/vmq_exhook/notices
cp priv/protos/NOTICE dist/vmq_exhook/notices/exhook.proto
cp src/h2/NOTICE dist/vmq_exhook/notices/h2
file=vmq_exhook-$version.tar.gz
tar -C dist -czf "dist/$file" vmq_exhook
(cd dist && sha256sum "$file" > "$file.sha256")
echo "dist/$file"
