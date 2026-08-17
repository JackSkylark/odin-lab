# Toolchain gotchas

**On macOS, shared raylib lives in `vendor/raylib/macos/` for ALL arches.**
`raylib.odin` in current Odin references `macos/libraylib.550.dylib`
(universal binary) unconditionally on Darwin; `macos-arm64/` only contains
raygui. An rpath pointing at `macos-arm64/` fails at dlopen with
"Library not loaded: @rpath/libraylib.550.dylib". Older community templates
predate this layout — don't copy their arch-switching logic.

**`ols --version` hangs forever.** OLS has no version flag; like any LSP
server it starts serving on stdio and blocks on stdin. To check an install,
list the binary or run `odinfmt` (which does print usage) instead.

**OLS release binaries are platform-suffixed and won't land on PATH by default.**
The GitHub release zip contains `ols-arm64-darwin` / `odinfmt-arm64-darwin`.
The mise pin uses `rename_exe = { "ols-*" = "ols", "odinfmt-*" = "odinfmt" }`
to fix this. Don't simplify the pin back to a plain version string.

**odin and ols must share the same `dev-YYYY-MM` tag.** They share a parser;
mismatches cause bogus diagnostics and broken completion. OLS tags lag Odin's
monthly releases by a month or two — pin both to the newest tag that exists on
*both* repos (check https://github.com/DanielGavin/ols/releases before bumping).
Update procedure: change both pins in `mise.toml` in one edit, `mise install`,
then `mise run check && mise run test`.

**Odin installs via mise's github backend, not a plugin.** If `mise install`
picks a wrong backend or fails asset detection, force it:
`mise use github:odin-lang/Odin@dev-YYYY-MM`.

**Hot reload requires raylib to be dynamically linked** (`-define:RAYLIB_SHARED=true`
plus an rpath to `$(odin root)/vendor/raylib/<platform>`). Statically linked
raylib state would live inside `game.dylib` and be destroyed on every reload —
symptoms are a crash or a dead window right after the first reload.
