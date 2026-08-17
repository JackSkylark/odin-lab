# Glossary

Project vocabulary. Use these terms in code, docs, and conversation; add new
ones as they emerge (via the `retro` skill or directly).

- **bake** — a build step that converts source assets (Aseprite, LDtk,
  dialogue text) into runtime data or generated Odin code. Baked output is
  never committed; it's always reproducible from `assets/`.
- **Game_Memory** — the single struct holding all persistent game state; the
  unit of survival across hot reloads (ADR-0002).
- **launcher** — the small `main_hot_reload` executable that loads `game.dylib`
  and swaps it on rebuild without losing `Game_Memory`.
- **room** — one LDtk level; the unit of level streaming and camera transitions.
- **sim package** — a headless Odin package containing game logic (no raylib
  import), unit-testable and framerate-independent.
- **tick** — one fixed-timestep simulation step (see `source/tick`), as opposed
  to a rendered frame.
