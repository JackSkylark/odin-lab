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

- `source/` — package `game`: game loop, input, rendering, `Game_Memory`,
  hot-reload API.
- `source/tick` — sim package: fixed-timestep accumulator.
- `source/world` — sim package: `Room` (LDtk level → collision grid, spawn,
  GridVania origin, and resolved neighbors), platformer physics (`Actor`,
  `player_step`), and headless room-transition detection/mapping. Sole owner of
  ldtk imports (ADR-0005).
- `source/main_hot_reload`, `source/main_release` — entry points.
- `libs/ldtk` — vendored odin-ldtk parser.

Collections: `game:` → `source/`, `libs:` → `libs/` (defined in build scripts,
mise tasks, and `ols.json`).

## Level flow

`assets/levels/world.ldtk` → parsed at load (temp memory) → one deep-copied
`world.Room` in `Game_Memory`. The room includes cardinal LDtk neighbors
resolved from level IIDs to identifiers. Crossing an open connected edge loads
the neighbor, maps the player through GridVania world coordinates, and replaces
the current room; the camera snaps per GDR-0002. F6 restarts and re-reads the
file, so level edits are testable in-game without a rebuild. Contract per room:
`Collision` IntGrid layer + `Player_Spawn` entity; `world_test.odin` loads the
shipped file in CI to enforce it.

## Planned (not built — check decision records before starting)

- Asset bake: Aseprite `.aseprite` → atlas + generated Odin (pure-Odin baker,
  no Aseprite CLI dependency).
- External `.ldtkl` level files once the LDtk editor is in regular use.
- Dialogue compiler: typed, build-time-checked conversation graphs (GDR-0001).
