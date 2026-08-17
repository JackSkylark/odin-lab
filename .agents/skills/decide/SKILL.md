---
name: decide
description: >-
  Record a decision as an ADR (technical) or GDR (game design). Use whenever a
  question with more than one viable answer gets settled — architecture, data
  formats, save systems, physics, tooling, pipelines (ADR), or player-facing
  design like ability gating, progression sequencing, dialogue behavior,
  difficulty (GDR). Also use when you notice an undocumented decision already
  embedded in code, or when an existing decision must change (supersede it).
  Trigger phrases: "let's go with", "we decided", "record this", "ADR", "GDR",
  "why did we choose".
---

# Recording decisions

Two record types, same format:

- **ADR** (`docs/adr/`) — technical: how the software is built.
- **GDR** (`docs/gdr/`) — game design: how the game behaves for the player.
  If a decision is both (e.g., dialogue system), the GDR holds the design
  intent and an ADR holds the implementation choice, cross-referencing each other.

## Procedure

1. Read the target directory's `INDEX.md` to get the next number and check the
   decision isn't already covered (if it is and the answer is changing, you are
   superseding — see below).
2. Copy `references/template.md` from this skill into
   `docs/{adr|gdr}/{ADR|GDR}-NNNN-short-slug.md` and fill it in. Keep it under
   150 lines; Context should be 2–5 sentences, not a history lesson.
3. Add normative one-liners in **Rules** (MUST / MUST NOT) for anything an
   agent should obey mechanically, and a **Verify** command where compliance
   is checkable (a grep, a build flag, a test name). Why: prose without a
   check drifts into false confidence; a verify block keeps the record honest.
4. Add one line to `INDEX.md`: `NNNN | status | title | applies_to summary`.
5. If the decision constrains everyday work, ensure `AGENTS.md` points at it
   (usually the existing pointer to the INDEX is enough — don't duplicate rules).

## Status lifecycle

`proposed` → `accepted` → `superseded-by-NNNN`

- An agent may draft a `proposed` record on its own initiative (especially when
  it finds an undocumented decision in code). Only the human flips it to
  `accepted`.
- **Never edit an accepted record's substance.** Write a new record that
  supersedes it and update the old record's status line only. Why: records get
  cited by number in commits and conversations; rewriting history breaks every
  citation.
- Typo/link fixes in accepted records are fine.

## Drafting honesty

When drafting a record for a decision you inferred from code, you know the
*what* but are guessing the *why*. Say so explicitly in Context ("rationale
inferred — needs confirmation") rather than inventing a plausible rationale.
A fabricated why is the most damaging kind of documentation.
