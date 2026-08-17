#!/usr/bin/env bash
# Single static executable with debug symbols (for lldb/CodeLLDB).
set -eu
cd "$(dirname "$0")/.."

mkdir -p build/debug
odin build source/main_release \
	-collection:game=source -collection:libs=libs \
	-strict-style -vet -debug \
	-out:build/debug/game
echo "built build/debug/game"
