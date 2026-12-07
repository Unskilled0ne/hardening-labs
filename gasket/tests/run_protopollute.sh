#!/usr/bin/env bash
# Run the gasket prototype-pollution proof inside a pinned Node image.
set -uo pipefail

cd "$(dirname "$0")/.." || exit 1
docker run --rm -v "$PWD":/w -w /w \
  node:20-slim@sha256:2cf067cfed83d5ea958367df9f966191a942351a2df77d6f0193e162b5febfc0 \
  node tests/test_gasket.js
