#!/usr/bin/env bash
# Builds game.dylib for hot reload, and the launcher when it isn't running.
# The running launcher watches game.dylib's mtime and swaps it in live.
set -eu
cd "$(dirname "$0")/.."

OUT_DIR=build/hot_reload
mkdir -p "$OUT_DIR"

# raylib.odin references macos/libraylib.550.dylib (universal binary) on all
# Darwin arches; the macos-arm64/ dir only holds raygui. See docs/gotchas/toolchain.md.
ROOT=$(odin root)
case "$(uname -s)" in
	"Darwin") RAYLIB_DIR="$ROOT/vendor/raylib/macos" ;;
	*) echo "unsupported platform for hot reload: $(uname -sm)" >&2; exit 1 ;;
esac

# Shared raylib + rpath is mandatory for hot reload — see ADR-0001 / docs/gotchas/toolchain.md.
odin build source \
	-build-mode:dll \
	-define:RAYLIB_SHARED=true \
	-extra-linker-flags:"-Wl,-rpath,$RAYLIB_DIR" \
	-collection:game=source -collection:libs=libs \
	-strict-style -vet -debug \
	-out:"$OUT_DIR/game_tmp.dylib"
mv "$OUT_DIR/game_tmp.dylib" "$OUT_DIR/game.dylib"

# Skip the launcher while it's running: rebuilding the dylib is the reload signal.
if pgrep -fq "$OUT_DIR/game_hot_reload"; then
	echo "hot reloading: rebuilt $OUT_DIR/game.dylib"
	exit 0
fi

odin build source/main_hot_reload \
	-extra-linker-flags:"-Wl,-rpath,$RAYLIB_DIR" \
	-collection:game=source -collection:libs=libs \
	-strict-style -vet -debug \
	-out:"$OUT_DIR/game_hot_reload"
echo "built $OUT_DIR/game_hot_reload and $OUT_DIR/game.dylib"
