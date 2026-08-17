# Architecture overview

Current state: walking skeleton (2026-08-17). Update this file when the shape
of the system changes, not for individual features.

## Runtime shape

Development builds follow the hot-reload pattern (ADR-0002):

```
main_hot_reload (launcher, stable process)
  └── dlopens build/hot_reload/game.dylib   ← rebuilt on save (mise watch build-hot)
        └── package game: Game_Memory + exported game_* API
```

Release builds (`source/main_release`) import package `game` statically —
same code, no dylib.

The frame loop separates a fixed-timestep simulation (60 Hz, `source/tick`
accumulator) from rendering. Sim packages never import raylib (ADR-0001);
rendering reads sim state and interpolates.

## Packages

- `source/` — package `game`: game loop, rendering, `Game_Memory`, hot-reload API.
- `source/tick` — sim package: fixed-timestep accumulator.
- `source/main_hot_reload`, `source/main_release` — entry points.

Sub-packages are importable via the `game:` collection (defined in build
scripts and `ols.json`).

## Planned (not built — check decision records before starting)

- Asset bake: Aseprite `.aseprite` → atlas + generated Odin (pure-Odin baker,
  no Aseprite CLI dependency); LDtk parsed at runtime with external `.ldtkl`
  level files.
- Dialogue compiler: typed, build-time-checked conversation graphs (GDR-0001).
- Vendored libs will live in `libs/` as a collection when the pipelines land
  (adding any is an ask-the-human-first action).
