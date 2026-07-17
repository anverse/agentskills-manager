# ADR-015: CLI Flags — Config Override and Working Directory

**Status:** Accepted
**Date:** 2026-07-17

## Context

By default, `asm` operates in the current working directory: it resolves the config file there (via the priority chain in ADR-008), installs skills relative to that directory, and writes the lockfile there.

Two scenarios break this default:

1. **Custom config filename** — a project wants to use a name outside the resolution chain (e.g. `skills-prod.yml`), or has multiple configs in the same directory.
2. **Different working directory** — a user wants to target a subdirectory (e.g. in a monorepo) without `cd`-ing there first, or a CI script runs `asm` from a repo root but targets a specific package.

The lockfile path can already be overridden inside the config via `lockfile:` (ADR-009). Config filename should be equally controllable.

## Decision

Two global flags, available on all commands:

### `--config <file>` (short: `-f`)

Explicitly specifies the config file to use. Skips the resolution chain entirely. Path is interpreted relative to the **invocation directory** (where the command is run).

`--config` affects only two things: which config file is read, and where the lockfile is written (always alongside the config file). It does **not** change the working directory — skill installation paths still resolve relative to workdir (CWD by default, or explicit `--workdir`).

```bash
# Use a non-standard config name in the current project
asm install --config ./skills-prod.yml
# Config:   ./skills-prod.yml
# Lockfile: ./skills-prod.lock  (next to the config)
# Skills:   install relative to CWD  (unchanged)
```

### `--workdir <dir>` (short: `-C`)

Sets the working directory for the entire operation. Config resolution (via the priority chain), skill installation paths, and lockfile all resolve relative to `<dir>`. Equivalent to `cd <dir> && asm ...` without changing the shell's actual working directory.

```bash
# Target a monorepo package; everything operates within that directory
asm install --workdir ./packages/frontend
# Config:   found via resolution chain inside ./packages/frontend/
# Lockfile: ./packages/frontend/agentskills.lock
# Skills:   install relative to ./packages/frontend/
```

### Using both together

The flags are fully independent and compose cleanly:

```bash
# Shared config file, skills installed into a specific package
asm install --workdir ./packages/frontend --config ./shared/base-skills.yml
# Config:   ./shared/base-skills.yml  (relative to invocation CWD)
# Lockfile: ./shared/base-skills.lock (next to config)
# Skills:   install relative to ./packages/frontend/
```

## Why `--config` does not implicitly set workdir

An earlier draft of this ADR made `--config` implicitly set the workdir to the config file's parent directory. This was intended to make the common case easier but conflicts with ADR-008's valid config locations.

Specifically: `.agents/skills.yml` is a supported config filename (the config lives inside `.agents/`, a subdirectory of the project root). If `--config` implicitly set workdir to the config's parent, the workdir would become `.agents/` — meaning skills would install relative to `.agents/`, not the project root. That is wrong.

The clean separation avoids this:
- **`--config` = which file to read** (and where to write its lockfile)
- **`--workdir` = where to install skills**

The two concerns are orthogonal. Making `--config` change the workdir would silently couple them and produce surprising behavior for the `.agents/` case.

## `.agents/skills.yml` example

```bash
asm install
# Config:   .agents/skills.yml  (found via resolution chain)
# Lockfile: .agents/skills.lock (alongside config)
# Skills:   install to .claude/skills/, .agents/skills/ etc. — all relative to CWD (project root) ✓
```

No flags needed. Workdir stays as the project root. Config and lockfile live together in `.agents/`. Skills install correctly relative to the project root.

## Default behavior (no flags)

Everything relative to the current working directory. Config resolved via the priority chain in ADR-008. Unchanged from the baseline.

## Flag naming rationale

`-f` for config follows Docker Compose (`-f`/`--file`) — the established convention for overriding a primary config file.

`-C` for workdir follows `make -C` and `git -C` — the established convention for "run as if in this directory."

Long forms (`--config`, `--workdir`) are chosen for clarity over shorter alternatives (`--dir`, `--path`), since `--path` would be ambiguous given the skill config also uses a `path:` key.

## Consequences

- Enables custom config filenames without disrupting skill installation paths
- Enables monorepo workflows: `asm install --workdir ./packages/frontend` per package
- Enables shared configs: `--config ./shared/skills.yml --workdir ./packages/app`
- Reality check: most users will never use either flag — the defaults cover the common case. These flags exist for the edge cases.
