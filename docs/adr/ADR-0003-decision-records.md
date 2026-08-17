---
id: ADR-0003
status: accepted
date: 2026-08-17
applies_to:
  - "docs/**"
---

# ADR-0003: Decisions are recorded as ADRs (technical) and GDRs (game design)

## Context

Agents are the primary developers; without durable decision records every
session re-litigates settled questions or silently contradicts them. The
chatto-is-robots workflow demonstrated a two-track split (technical vs
product/feature records) that maps cleanly onto a game: how it's built vs how
it plays.

## Decision

Numbered, immutable records: `docs/adr/` for technical decisions, `docs/gdr/`
for game-design decisions, each with an `INDEX.md` agents scan before
architectural or design-shaping work. Format and lifecycle are defined in the
`decide` skill (`.agents/skills/decide/`).

## Rules

- MUST consult the relevant INDEX.md before making or changing an
  architectural/design decision.
- MUST NOT edit an accepted record's substance — supersede it.
- MUST include a Verify block (or an explicit "not mechanically checkable").

## Verify

```sh
ls docs/adr/INDEX.md docs/gdr/INDEX.md
```

## Consequences

Decisions survive session boundaries and are citable by number. Cost: small
per-decision overhead; mitigated by keeping records under 150 lines.
