# Agent guide

Orientation for AI agents (and new contributors) working in this repository.

## What this is

`agentskills-manager` (binary: `asm`) is a Go CLI — a package manager for
[agentskills](https://agentskills.io). Projects declare skills in
`agentskills.yml`, `asm` pins them in `agentskills.lock` and installs them
into agent skill directories (`.agents/skills/`, `.claude/skills/`, …).

The project is in the concept & development phase: the spec is largely
complete, the implementation is not. The root `readme.md` describes the
**target** design, not necessarily current behavior.

## Source of truth, in order

1. **`spec/`** — the authoritative design. `spec/goals.md` fixes what asm is
   for and what it will never do. `spec/decisions/` holds one ADR per
   architectural decision; `spec/schema/v1.schema.json` is the machine-readable
   config schema; `spec/milestones/` holds the implementation roadmap.
2. **`readme.md`** — canonical user-facing documentation.
3. **Code** — implements the spec; where code and spec disagree, the spec wins
   (or the spec needs a new/amended ADR).

Before changing any design-level behavior (commands, flags, config keys,
file locations, resolution rules), check `spec/readme.md`'s ADR index — there
is almost certainly an ADR covering it. Design changes require updating or
adding an ADR, not just editing code.

## Repository layout

```
cmd/asm/              # main entry point (thin; wiring only)
internal/             # implementation packages (cli, buildinfo, …)
test/e2e/             # testscript-based end-to-end tests (*.txtar scripts)
scripts/              # release + smoke-test scripts
examples/             # example agentskills.yml configurations
spec/                 # authoritative specification: ADRs, schema, milestones
docs/                 # supplementary documentation (e.g. supported agents)
bin/, dist/           # build artifacts — generated, never edit or commit
```

## Building and testing

Development uses [go-task](https://taskfile.dev) (see `taskfile.yml`); the Nix
dev shell (`nix develop`, or direnv) provides Go, Task, and GoReleaser at
pinned versions.

```sh
task verify      # lint + build + test + e2e — run this before committing
task build       # build bin/asm
task test        # unit tests
task e2e         # end-to-end testscript suite
task lint        # go vet + gofmt check
task fmt         # format Go sources
```

More detail (release process, smoke tests, running without installing):
`development.md`.

## Conventions and constraints

- **Windows is a first-class platform** (ADR-016). Use `filepath` (never
  hardcoded `/`), `os.UserHomeDir()`/`os.UserConfigDir()`. The install
  mechanism symlinks on Unix and copies on Windows. CI runs the full suite on
  `windows-latest` — code that only works on Unix will fail CI.
- **Testability by injection**: commands receive `stdout`/`stderr` writers
  (see `internal/cli`). Keep new commands testable the same way.
- **E2E tests** are [testscript](https://pkg.go.dev/github.com/rogpeppe/go-internal/testscript)
  `.txtar` files in `test/e2e/testdata/script/`. Add one per new command or
  user-visible behavior.
- **Two build definitions on purpose**: `.goreleaser.yaml` (release archives,
  brew/scoop publishing) and `flake.nix` (Nix package + dev shell) duplicate
  the build flags. When changing ldflags or build settings, update **both**.
- **Releases** are cut only via `task release VERSION=vX.Y.Z` — never tag by
  hand; the script keeps the flake version in sync with the tag.
- Naming: the module is `github.com/anverse/agentskills-manager`, the binary
  is `asm` (ADR-001). Docs files are lowercase (`readme.md`, `development.md`).

## Design philosophy (recurring themes in ADRs)

- Scope is fixed in `spec/goals.md`. A feature must serve a goal there and
  touch no non-goal. Anything outside needs an ADR that amends it first.
- npm-style package manager mental model: `install`, `add`, `remove`,
  `upgrade` — not Terraform-style `plan`/`apply` (ADR-013).
- "No magic": resolution rules must be short enough to state in one sentence;
  explicit escape hatches (`path:`, `--config`, `--workdir`) over configurable
  discovery (ADR-014, ADR-015).
- Everything is git; no central registry, no credential management (ADR-002).
- Reproducibility first: manifest + lockfile are committed; drift should be
  visible (`asm diff`) and loud errors beat silent mismatches.
