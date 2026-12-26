#!/usr/bin/env bash
# Runs the tests within a checkout of VerneMQ, as they need its plugin system.
#
#   scripts/test.sh PATH_TO_VERNEMQ
set -euo pipefail

plugin=$(cd "$(dirname "$0")/.." && pwd)
cd "${1:?path to a checkout of VerneMQ}"
rm -rf apps/vmq_exhook
mkdir apps/vmq_exhook
cp -r "$plugin"/{src,priv,test,rebar.config} apps/vmq_exhook/
./rebar3 ct --suite apps/vmq_exhook/test/vmq_exhook_SUITE
