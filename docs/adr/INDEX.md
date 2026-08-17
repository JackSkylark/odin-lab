# ADR Index

Read this before architectural work. Load only records whose `applies_to`
matches the files you're touching. Add records with the `decide` skill.

| # | Status | Title | Governs |
| --- | --- | --- | --- |
| 0001 | accepted | Render with `vendor:raylib` | source/, scripts/ |
| 0002 | accepted | Hot-reloadable game dylib, all state in `Game_Memory` | source/ |
| 0003 | accepted | Decisions recorded as ADRs + GDRs | docs/ |
| 0004 | accepted | mise pins toolchain and is the sole task runner | mise.toml, scripts/ |
| 0005 | accepted | Levels load from LDtk JSON at runtime via vendored odin-ldtk | source/world/, libs/ldtk/, assets/levels/ |
| 0006 | proposed | Interpolate fixed-timestep state for rendering | source/ |
