---
id: ADR-0006
status: proposed
date: 2026-08-17
applies_to:
  - "source/**"
---

# ADR-0006: Interpolate fixed-timestep state for rendering

## Context

The simulation advances at 60 Hz while the game may render at a higher or
non-divisible display refresh rate. Drawing only the latest simulation state
repeats positions across frames, producing visible judder or double images;
running the simulation at the display rate would sacrifice determinism. The
alternatives considered were rendering raw state, extrapolating beyond the
latest tick, and interpolating the two most recent tick states.

## Decision

Keep simulation at a fixed 60 Hz and render motion by interpolating from the
previous tick state to the current tick state using the accumulator alpha.
The sim owns the interpolation source: `Actor.prev_pos` is snapshotted at the
top of the sim step, and non-simulated moves go through `actor_teleport`, so
rendering code cannot forget to maintain it. Request v-sync for presentation,
with a high `SetTargetFPS` cap kept as a backstop — the v-sync hint is
advisory, and raylib waits for the later of the two, so the cap costs nothing
where v-sync works and prevents busy-spinning where it doesn't.

## Rules

- MUST keep `prev_pos` on `world.Actor`, snapshotted by the sim step — never
  mirrored manually at call sites.
- MUST route non-simulated position changes (spawn, room transition, respawn)
  through `world.actor_teleport`; writing `pos` directly leaves a one-frame streak.
- MUST derive render interpolation alpha from `tick.ticker_alpha` and use
  `core:math.lerp` rather than hand-rolled interpolation.
- MUST NOT feed interpolated state back into simulation or collision logic.
- MUST request v-sync before window creation and keep a frame-rate backstop cap.

## Verify

```sh
mise run test
grep -n 'VSYNC_HINT\|SetTargetFPS\|ticker_alpha' source/game.odin
grep -n 'prev_pos' source/world/physics.odin
```

## Consequences

Motion remains smooth across common display refresh rates while simulation
stays deterministic and testable. Rendering intentionally trails the newest
simulation state by at most one tick (16.7 ms); extrapolation may be reconsidered
only if measured input latency outweighs its collision and correction artifacts.
