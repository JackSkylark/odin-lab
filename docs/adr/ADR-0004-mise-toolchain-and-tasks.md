---
id: ADR-0004
status: accepted
date: 2026-08-17
applies_to:
  - "mise.toml"
  - "scripts/**"
---

# ADR-0004: mise pins the toolchain and is the sole task runner

## Context

Odin has no package manager and its compiler + language server (OLS) must stay
version-matched. Task-runner candidates: Makefile, just, mise tasks. mise
already manages the tool versions; its tasks inherit the pinned toolchain
automatically (no PATH drift), support `sources`/`outputs` freshness skipping,
and `mise tasks` gives agents a self-documenting command list.

## Decision

`mise.toml` pins `odin` and `ols` (same `dev-YYYY-MM` tag, always updated
together) and defines every canonical task. Tasks wrap plain shell scripts in
`scripts/` so the raw `odin build` incantations remain usable without mise.

## Rules

- MUST run builds/tests through `mise run …` (or scripts/) — never ad-hoc
  `odin build` variants with different flags.
- MUST update `odin` and `ols` pins in the same change, to the same tag.
- MUST keep `-strict-style -vet` in every build/check/test invocation.

## Verify

```sh
grep -c "strict-style" scripts/*.sh mise.toml
```

## Consequences

One entry point for humans and agents; reproducible toolchain per-clone. Cost:
contributors need mise installed; OLS's monthly tags lag Odin's, so the pin is
sometimes a month or two behind the newest compiler (see docs/gotchas/toolchain.md).
