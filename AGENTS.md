# odin-vn — Agent Guide

## Project status

Pre-alpha foundation. No gameplay yet. Current milestone: walking skeleton — a
hot-reloadable raylib window with a fixed-timestep sim loop. No compatibility
promises of any kind (saves, formats, APIs).

## What this is

A 2D metroidvania in Odin with a deep, character-driven conversation system as
a core pillar. Levels are authored in LDtk, art in Aseprite. AI agents are the
primary developers of this repo; humans direct and review.

## Commands (always via mise — tools are version-pinned)

- `mise run check` — type-check + vet everything. Fast; run before finishing any change.
- `mise run test` — run all tests (headless, no window needed).
- `mise run build` — debug build → `build/debug/game`.
- `mise run dev` — run the game with hot reload. In a second terminal,
  `mise watch build-hot` rebuilds the game dylib on save; the running game swaps it in.
- `mise run fmt` — format Odin code (odinfmt).
- `mise tasks` — list everything else.

Done means: `mise run check` and `mise run test` pass, new logic has a test,
and any decision made along the way is recorded (see `decide` skill).

## Code conventions (what the compiler doesn't enforce)

- Types and enum variants `Ada_Case`; procs/vars/fields `snake_case`;
  constants `SCREAMING_SNAKE_CASE`; packages short snake_case.
- All builds use `-strict-style -vet`. Code that fails them is not done.
- All persistent game state lives in `Game_Memory` (`source/game.odin`). Never
  store raw pointers into game state across frames — use handles/indices.
  Why: `Game_Memory` survives hot reload; pointers into reloaded code/data don't.
- Simulation logic is fixed-timestep (see `source/tick`) and must not import
  raylib. Why: sim packages are the unit-testable, headless part of the game;
  raylib stays quarantined in rendering/input/platform code.
- Per-frame scratch allocations use `context.temp_allocator`; it is freed once
  per frame in `game_update`.

## Repo map

- `source/` — the game (package `game`); sub-packages import each other via the
  `game:` collection. Entry points: `source/main_hot_reload/` (dev launcher),
  `source/main_release/` (single static executable).
- `libs/` — vendored third-party Odin packages (`libs:` collection), each with
  a `VENDORED.md` provenance note. Adding one is ask-the-human-first.
- `assets/` — source assets (LDtk levels now; Aseprite art and audio later).
- `scripts/` — the raw `odin build` incantations that mise tasks wrap.
- `docs/adr/` and `docs/gdr/` — technical and game-design decision records.
  **Read each INDEX.md before architectural or design-shaping work. Record new
  decisions with the `decide` skill.**
- `docs/gotchas/` — hard-won toolchain/library pitfalls. Check here first when
  something behaves inexplicably.
- `docs/GLOSSARY.md` — project vocabulary. Use these terms; add new ones as they emerge.
- `.agents/skills/` — skills, harness-agnostic (`.claude/skills` is a symlink to it).

## Workflow rules

Always:
- Run `mise run check` and `mise run test` before declaring work done.
- Record settled decisions via the `decide` skill; new terms go in the glossary.
- Persist non-obvious lessons via the `retro` skill — route them, don't dump them here.

Ask the human first:
- Adding any dependency (vendored Odin packages count).
- Changing tool pins in `mise.toml`, save/serialization formats, or `scripts/build_*`.

Never:
- Commit or push unless asked.
- Edit an accepted ADR/GDR — supersede it with a new one.
- Add TODO comments, dead code, or speculative abstractions/skills.

## Toolchain notes

`odin` and `ols` are pinned in `mise.toml` and MUST stay on the same
`dev-YYYY-MM` tag — they share a parser. Details, update procedure, and known
install issues: `docs/gotchas/toolchain.md`.
