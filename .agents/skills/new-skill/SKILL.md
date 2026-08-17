---
name: new-skill
description: >-
  Create or revise a skill in this repo. Use whenever someone says "make a
  skill", "add a skill", "we keep re-explaining X", or when the same
  multi-step procedure has been performed repeatedly across sessions and will
  recur. Also use to review an existing skill that isn't triggering or has
  grown stale. Covers the triage (skill vs AGENTS.md rule vs docs page), the
  SKILL.md format, and description-writing so the skill actually fires.
---

# Creating a new skill

## Step 1 — Triage: is a skill even the right container?

A skill is procedural knowledge: *how to perform a recurring task*. Before
creating one, pick the right home for the knowledge:

| The knowledge is… | Put it in… |
| --- | --- |
| A universal rule that applies to every change | One line in `AGENTS.md` (keep that file under ~150 lines — it's a budget, not a suggestion) |
| A settled choice between alternatives | An ADR/GDR via the `decide` skill |
| A conditional pitfall ("when using X, beware Y") | A page in `docs/gotchas/` |
| A recurring multi-step *procedure* | A skill — but only if it has happened ≥3 times and will keep happening |

If the task is one-off or speculative ("we might need this later"), stop.
Speculative skills rot and dilute the catalog.

## Step 2 — Write the description first

The `description` is the only thing loaded when a harness decides whether to
use the skill. Models under-trigger skills, so be deliberately pushy:

- Third person, starts with a verb phrase: "Create or revise…", "Record a…".
- Pack in concrete trigger phrases users/agents actually say (quote them).
- State when NOT to use it if adjacent skills exist.
- Max ~1,024 chars; aim for 2–4 dense sentences.

## Step 3 — Write the body

- `name` in frontmatter must equal the directory name: lowercase, hyphens.
- Body under 200 lines (hard ceiling 500). It loads into a working context —
  every line costs the reader.
- State each rule *and its why* — the why is what lets an agent generalize
  correctly instead of pattern-matching.
- Deterministic multi-step commands go in `scripts/` inside the skill dir;
  long reference material goes in `references/` and is linked, not inlined.
- One good example beats three paragraphs of prose.

## Step 4 — Register and verify

1. Create the directory under `.agents/skills/<name>/` (never under
   `.claude/` — that path is a symlink; the canonical home is `.agents/`).
2. Skills silently fail to fire in roughly half of applicable cases across
   harnesses. If the skill guards something important, add a one-line fallback
   pointer in the relevant section of `AGENTS.md` (e.g., "record decisions
   with the `decide` skill").
3. Sanity-check: does `name` match the dir? Is the description trigger-rich?
   Is the body under 200 lines? Does every rule carry its why?

## Maintenance

When a skill misfires or goes stale, fix it in the same session the problem
was noticed (or route it through the `retro` skill). A wrong skill is worse
than no skill: agents can't tell which half to trust.
