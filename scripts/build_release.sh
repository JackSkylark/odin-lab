#!/usr/bin/env bash
# Optimized release build.
set -eu
cd "$(dirname "$0")/.."

mkdir -p build/release
odin build source/main_release \
	-collection:game=source -collection:libs=libs \
	-strict-style -vet \
	-o:speed \
	-out:build/release/game
echo "built build/release/game"
