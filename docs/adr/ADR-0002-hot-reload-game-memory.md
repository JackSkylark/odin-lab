---
id: ADR-0002
status: accepted
date: 2026-08-17
applies_to:
  - "source/**"
---

# ADR-0002: Hot-reloadable game dylib with all state in `Game_Memory`

## Context

Fast iteration is the top developer-experience priority. The Odin community
idiom (Zylinski's template, used to ship commercial games) compiles gameplay
code as a dynamic library that a small launcher reloads on change, preserving
game state across reloads. The alternative — a single static binary rebuilt
and restarted each change — loses all in-game state every iteration.

## Decision

Gameplay code lives in package `game` (`source/`), built as a dylib for
development. All persistent state lives in one `Game_Memory` struct; the
launcher (`source/main_hot_reload/`) holds the pointer across reloads.
Release builds (`source/main_release/`) import the same package statically —
no dylib in shipped builds.

## Rules

- MUST keep every piece of persistent game state inside `Game_Memory`.
  Package-level mutable variables are wiped on reload.
- MUST NOT store raw pointers into `Game_Memory` across frames — use
  handles/indices. Pointers into a reloaded dylib's data are dangling.
- MUST route per-frame scratch through `context.temp_allocator` (freed once
  per frame in `game_update`).
- Simulation runs on a fixed timestep (`source/tick`); rendering interpolates.
  Gameplay MUST NOT depend on render framerate.

## Verify

```sh
odin check source/main_release -collection:game=source -strict-style -vet
```

## Consequences

Sub-second code iteration with live state. Costs: exported proc API between
launcher and game must stay in sync; `Game_Memory` layout changes force a
restart (the launcher detects size changes and restarts automatically).
