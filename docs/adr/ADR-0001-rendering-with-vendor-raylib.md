---
id: ADR-0001
status: accepted
date: 2026-08-17
applies_to:
  - "source/**"
  - "scripts/**"
---

# ADR-0001: Render with `vendor:raylib`

## Context

A 2D pixel-art metroidvania needs a rendering/platform layer. Candidates:
`vendor:raylib` (ships inside the Odin toolchain), sokol-odin (thin GPU
abstraction, external dependency, bring-your-own sprite batcher), `vendor:sdl3`
(lower-level still), and Zylinski's in-progress karl2d (not mature). raylib has
the deepest Odin ecosystem: the community hot-reload template, book, tutorials,
and a shipped commercial game (CAT & ONION) all target it.

## Decision

Use `vendor:raylib` for rendering, input, audio, and windowing. Dynamically
linked in hot-reload builds, statically linked in debug/release builds.

## Rules

- MUST NOT import raylib in simulation packages (they stay headless/testable).
- MUST pass `-define:RAYLIB_SHARED=true` in hot-reload builds — statically
  linked raylib state would live in the game dylib and be wiped on reload.

## Verify

```sh
grep -rl "vendor:raylib" source/tick && echo "VIOLATION: raylib in sim package" || echo ok
```

## Consequences

Maximum productivity and discoverability for agents; less renderer control
(no custom GPU pipeline without effort). Revisit if we need shader-heavy
effects raylib can't express, or when karl2d matures.
