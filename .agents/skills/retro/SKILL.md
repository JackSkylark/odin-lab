---
name: retro
description: >-
  Capture lessons from the current session so future agents don't repeat
  mistakes. Use at the end of any session where something non-obvious was
  learned — a wrong assumption, a toolchain surprise, a corrected approach, a
  library quirk — or immediately after recovering from a significant mistake.
  Trigger phrases: "remember this", "retro", "lessons learned", "don't do that
  again", "why did that fail". Not for recording decisions (use `decide`) or
  recurring procedures (use `new-skill`).
---

# Session retrospective

## Step 1 — Harvest

Scan the session for moments where reality differed from expectation:
assumptions that were wrong, commands that failed surprisingly, guidance the
human gave that corrected your approach, anything you'd want the next agent to
know on day one. Most sessions yield 0–2 real lessons; finding nothing is a
valid outcome — do not manufacture insights.

## Step 2 — Route each lesson (this is the whole game)

Appending every lesson to one file is the documented failure mode: the file
grows, adherence drops, and eventually agents follow none of it. Route instead:

| Lesson shape | Destination |
| --- | --- |
| Universal rule, and this is the **second time** it's bitten us | One line in `AGENTS.md` (with its why) |
| Universal rule, first occurrence | Nowhere yet — note it in the session summary; promote on repeat |
| Conditional pitfall ("when doing X, Y happens") | `docs/gotchas/<domain>.md` — create the file if the domain is new |
| A choice was actually settled | `decide` skill → ADR/GDR |
| A recurring procedure crystallized | `new-skill` skill |
| New project vocabulary | `docs/GLOSSARY.md` |
| Only mattered this session | Nowhere. Let it go. |

## Step 3 — Propose, don't commit

Present the routed lessons to the human as a short list — destination, exact
text to add — and wait for approval before writing. Why: unreviewed
auto-appended "lessons" are how instruction files rot; the human is the filter
that keeps the corpus trustworthy.

## Step 4 — Prune while you're there

When touching `AGENTS.md` or a gotcha file, check for entries that are now
false, enforced by tooling, or obsolete — propose deleting them in the same
pass. A stale rule is worse than a missing one: it poisons trust in every
neighboring rule.

## Gotcha file format

One `docs/gotchas/<domain>.md` per domain (`toolchain.md`, `raylib.md`,
`ldtk.md`…). Each entry: a bold one-line symptom, then cause and fix in 2–4
lines. Newest entries at the top. Delete entries that upstream fixes make obsolete.
