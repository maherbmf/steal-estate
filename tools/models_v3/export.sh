#!/usr/bin/env bash
# Rebuilds the toy models. $1 = folder with node_modules/three in it.
cd "$(dirname "$0")/../.." || exit 1
mkdir -p "$1/models_v3" && cp tools/models_v3/*.mjs "$1/models_v3/" && node "$1/models_v3/export.mjs" "$(pwd -W 2>/dev/null || pwd)/assets/models/toy"
