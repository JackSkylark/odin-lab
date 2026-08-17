---
id: GDR-0001
status: proposed
date: 2026-08-17
applies_to:
  - "source/**"
  - "assets/dialogue/**"
---

# GDR-0001: Dialogue system — ink-inspired authoring, strongly typed at compile time

## Context

Deep character-driven conversation is a core pillar of the game, not a
bolt-on. The founding direction from the project owner: an authoring model in
the spirit of inkle's ink (branching flow, weave-style choices, state that
threads through conversations), but with a strongly typed design-time/code-time
representation so errors surface at compile time rather than in playtesting.
This is a direction statement; the concrete design (own DSL vs ink subset,
runtime model, how dialogue state meets `Game_Memory`) is future work.

## Decision

Dialogue is authored as data (ink-like source, not hand-written Odin) and
compiled by a build step into typed Odin code/data — the same
source → bake → generated pattern used for art and levels. Dangling knot
references, unknown characters/variables, and type errors in conditions MUST
fail the build, not the playthrough.

## Rules

- MUST surface dialogue graph errors (broken references, type mismatches) at
  build/compile time.
- MUST keep dialogue authoring in version-controlled text files that diff cleanly.
- MUST NOT hand-write conversation flow directly in gameplay code.

## Verify

```sh
# not mechanically checkable yet — no dialogue pipeline exists
echo "revisit when the dialogue compiler lands"
```

## Consequences

Requires building a dialogue compiler (real, non-trivial scope) — accepted
because conversation quality is a pillar. The compiler slots into the existing
bake-step architecture. Superseding records will pin down the concrete DSL and
runtime once designed.
