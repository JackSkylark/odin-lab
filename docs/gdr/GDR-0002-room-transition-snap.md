---
id: GDR-0002
status: proposed
date: 2026-08-17
applies_to:
  - "source/game.odin"
  - "source/world/**"
---

# GDR-0002: Room transitions snap immediately to the adjacent room

## Context

Crossing an open room edge needs a presentation rule before connected rooms
can be implemented. The viable first-pass options are an instant camera snap,
a camera slide between rooms, or a fade through a transition screen. This
pre-alpha milestone prioritizes proving traversal and coordinate continuity.

## Decision

When the player's center crosses an open connected edge, the game instantly
replaces the visible room and snaps the camera to it while preserving the
player's world-space motion.

## Rules

- MUST hand off rooms when the player's center crosses the shared boundary
  plane.
- MUST use the player's half-size overlap as spatial hysteresis against an
  immediate reverse handoff.
- MUST preserve the player's mapped position and velocity across the boundary.
- MUST snap the fit-to-window camera to the destination room without a slide
  or fade.

## Verify

```sh
mise run test
```

## Consequences

Transitions are mechanically clear and require no transition state or timing,
but the room boundary is visually abrupt. Revisit this decision after playtests
can compare the snap against a slide or fade in rooms with final art.
