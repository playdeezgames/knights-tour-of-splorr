#!/usr/bin/env bash
# Native tests of the rules and screens, then the real wasm build (int is 32 bits there).
set -euo pipefail
cd "$(dirname "$0")/.."
ODIN="${ODIN:-odin}"
"$ODIN" test odin -o:speed -vet-unused -vet-shadowing
tools/build.sh
