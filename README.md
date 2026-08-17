# odin-vn

A 2D metroidvania in [Odin](https://odin-lang.org/) with a deep,
character-driven conversation system. Levels in [LDtk](https://ldtk.io/),
art in [Aseprite](https://www.aseprite.org/). Built agent-first: AI agents are
the primary developers; humans direct and review.

## Getting started

Requires [mise](https://mise.jdx.dev/) and macOS (other platforms not wired up yet).

```sh
mise install     # pinned Odin compiler + OLS language server
mise run dev     # build and run with hot reload
mise run test    # run tests
mise tasks       # everything else
```

For the hot-reload loop, run `mise watch build-hot` in a second terminal —
saving an `.odin` file rebuilds the game dylib and the running game swaps it
in without losing state. F5 forces a reload, F6 a full restart.

VS Code: install the recommended extensions when prompted (OLS + CodeLLDB).

## Orientation

- **[AGENTS.md](AGENTS.md)** — how to work in this repo (humans and agents alike).
- **[docs/adr/](docs/adr/INDEX.md)** and **[docs/gdr/](docs/gdr/INDEX.md)** —
  technical and game-design decision records.
- **[docs/architecture/overview.md](docs/architecture/overview.md)** — system shape.
- **[.agents/skills/](.agents/skills/)** — workflow skills (harness-agnostic).
