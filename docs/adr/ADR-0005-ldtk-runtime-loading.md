---
id: ADR-0005
status: accepted
date: 2026-08-17
applies_to:
  - "source/world/**"
  - "libs/ldtk/**"
  - "assets/levels/**"
---

# ADR-0005: Levels load from LDtk JSON at runtime via vendored odin-ldtk

## Context

Rooms are authored in LDtk. Options: parse the full `.ldtk` JSON at runtime,
bake to a binary format in a build step, or generate Odin code per level.
Runtime parsing wins at this scale (milliseconds per level) and keeps the
edit → play loop trivially short; bake steps earn their complexity only when
load time measurably hurts. Loader: jakubtomsu/odin-ldtk (canonical, matches
LDtk 1.5.3, two files) — vendored per the ask-first dependency rule.

## Decision

`libs/ldtk` (vendored, provenance in `VENDORED.md`) parses the project;
`source/world` converts levels into the engine-owned `Room` (collision grid +
spawn) and is the only package that touches ldtk types. The project file is
`assets/levels/world.ldtk`, single-file for now.

The level contract: an IntGrid layer named `Collision` (any non-zero = solid)
and an entity layer `Entities` containing one `Player_Spawn` per room.
`room_load` fails hard when either is missing.

## Rules

- MUST keep ldtk imports inside `source/world` — gameplay code sees only `Room`.
- MUST NOT hold pointers into the parsed project past load; `Room` deep-copies
  what it keeps (parse memory is temp-allocated).
- MUST keep `world_test.odin` loading the real shipped `.ldtk` so level edits
  that break the contract fail CI, not a playtest.
- When the LDtk editor enters regular use: enable external level files
  (`.ldtkl`) and keep minify OFF, for diffable per-room git history.

## Verify

```sh
grep -rl "libs:ldtk" source --include='*.odin' | grep -v "^source/world/" \
  && echo "VIOLATION: ldtk import outside source/world" || echo ok
```

## Consequences

Level edits are live: the file is re-read on F6 restart, no build step. The
current `.ldtk` is hand-authored; first open in the LDtk editor should be
re-saved so the editor normalizes it (CI's fixture test guards the contract).

Deferred wins noted for later: (1) codegen of typed entity structs + level
identifier constants from the `defs` section — entity `fieldInstances` come
back as untyped `json.Value`, and generated types would make level/schema
drift a compile error (same philosophy as GDR-0001); (2) mirror LDtk enums
into Odin with a name-match check in tests; (3) revisit baking only if
profiling shows JSON parse time matters.
