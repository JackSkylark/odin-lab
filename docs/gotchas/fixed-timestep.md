# Fixed-timestep gotchas

**Edge inputs (IsKeyPressed-style) get silently dropped on zero-tick frames.**
Frames and sim ticks are not 1:1: on any display faster than 60 Hz, many
frames run 0 ticks, and an edge sampled on one of those frames is gone by the
next. Symptom: intermittently ignored button presses that "work when you try
again". Fix pattern (see `queued_jump` in `source/game.odin`): latch the edge
in `Game_Memory` until a tick consumes it — never pass a raw per-frame edge
straight into `player_step`. Held state (`IsKeyDown`) is safe to pass raw.
Pair with a sim-side buffer window when the action should also tolerate
slightly-early presses (see `jump_buffer` in `source/world/physics.odin`).
