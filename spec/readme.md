# Spec

This directory contains the specification for `agentskills-manager`. It is the authoritative reference for how the tool is designed to work — separate from user-facing documentation (see the root `README.md`) and separate from implementation.

## Structure

```
spec/
  readme.md          ← this file
  goals.md           ← what asm is for and what it is not: start here
  decisions/         ← ADRs: one file per architectural decision
  concepts/          ← behavioral specs that span multiple commands/ADRs
  schema/            ← JSON Schemas for agentskills.yml and agentskills.lock
  milestones/        ← planned implementation milestones
```

## Goals

[Goals and non-goals](goals.md) fixes the purpose and scope of `asm`. Start there. Every decision below serves at least one goal and touches no non-goal.

## Milestones

| Milestone | Scope |
|-----------|-------|
| [v0.1](milestones/v0.1.md) | Release train v0.0.1 → v0.1.0: full ADR-013 command surface, first production-ready release |
| [v0.2](milestones/v0.2.md) | Local alias that renames a skill for agents (`name:` with frontmatter rewrite) |

## Decisions

Architectural decisions are recorded as ADRs in `spec/decisions/`. Ordered by when the decision was first captured (earliest first).

| ADR | Title | Status | Date |
|-----|-------|--------|------|
| [ADR-001](decisions/ADR-001-naming.md) | Project and CLI Naming | Accepted | 2026-05-13 |
| [ADR-002](decisions/ADR-002-source-types.md) | Source Types (v1) | Accepted | 2026-05-26 |
| [ADR-003](decisions/ADR-003-config-schema.md) | Config Validation Schema | Accepted | 2026-07-17 |
| [ADR-004](decisions/ADR-004-config-file-format.md) | Config File Format | Accepted | 2026-07-17 |
| [ADR-005](decisions/ADR-005-config-versioning.md) | Config Schema Versioning | Accepted | 2026-07-17 |
| [ADR-006](decisions/ADR-006-shorthand-syntax.md) | Shorthand Skill Syntax | Deferred | 2026-05-26 |
| [ADR-007](decisions/ADR-007-install-targets.md) | Install Targets | Accepted | 2026-05-26 |
| [ADR-008](decisions/ADR-008-config-filename.md) | Config Filename Resolution | Accepted | 2026-05-26 |
| [ADR-009](decisions/ADR-009-lockfile.md) | Lockfile Format and Naming | Accepted | 2026-07-17 |
| [ADR-010](decisions/ADR-010-implementation-language.md) | Implementation Language | Accepted | 2026-07-17 |
| [ADR-011](decisions/ADR-011-local-skill-modification.md) | Per-Project Skill Modification | Rejected | 2026-07-17 |
| [ADR-012](decisions/ADR-012-global-scope.md) | Global (User-Level) Skill Scope | Deferred | 2026-07-17 |
| [ADR-013](decisions/ADR-013-command-surface.md) | Command Surface | Accepted | 2026-05-13 |
| [ADR-014](decisions/ADR-014-skill-reference.md) | Skill Reference (`skill` vs `path`) | Accepted | 2026-07-17 |
| [ADR-015](decisions/ADR-015-cli-workdir-config-flag.md) | CLI Flags — Config Override and Working Directory | Accepted | 2026-07-17 |
| [ADR-016](decisions/ADR-016-windows-support.md) | Windows Support | Accepted | 2026-07-17 |
| [ADR-017](decisions/ADR-017-store-and-materialization.md) | Store and Materialization | Accepted | 2026-07-19 |
| [ADR-018](decisions/ADR-018-content-hash.md) | Content Hash Algorithm | Accepted | 2026-07-19 |
| [ADR-019](decisions/ADR-019-lockfile-schema.md) | Lockfile Schema | Accepted | 2026-07-19 |
| [ADR-020](decisions/ADR-020-git-execution.md) | Git Execution Strategy | Accepted | 2026-07-19 |
| [ADR-021](decisions/ADR-021-git-urls-and-revisions.md) | Git Source URLs and Revision Selection | Accepted | 2026-07-19 |
| [ADR-022](decisions/ADR-022-add-remove-cli.md) | `asm add` / `asm remove` Argument Grammar | Accepted | 2026-07-19 |
| [ADR-023](decisions/ADR-023-install-ownership.md) | Installed-Entry Ownership and Reconciliation Safety | Accepted | 2026-07-19 |
| [ADR-024](decisions/ADR-024-locked-install.md) | Locked Install | Proposed | 2026-12-01 |

## Concepts

Behavioral specifications that span multiple commands or ADRs — narrower than an ADR (no alternatives weighed), broader than a schema (they define observable behavior).

| Concept | Scope |
|---------|-------|
| [Install target resolution](concepts/install-targets.md) | Target → directory resolution, de-duplication by resolved path, installed-name uniqueness, plan output |
| [CLI output and exit codes](concepts/cli-output.md) | stdout/stderr discipline, exit codes (incl. `diff`/`validate`), color/TTY rules |
| [Manifest style and `asm init`](concepts/manifest-style.md) | Canonical key order, empty-`skills` validity, the exact `init` template |

## Config Schema

`spec/schema/v1.schema.json` is the JSON Schema (draft 2020-12) for `agentskills.yml` version 1. It is the machine-readable source of truth for config structure, and can be used for editor autocompletion and CI validation. Breaking schema changes produce a new file (`v2.schema.json`, etc.) rather than modifying the existing one.

`spec/schema/lock.v1.schema.json` is the equivalent schema for `agentskills.lock` (lockfile version 1, see ADR-019). Lockfile versions evolve independently of config versions.

To enable autocompletion in editors that support the yaml-language-server:

```yaml
# yaml-language-server: $schema=./spec/schema/v1.schema.json
version: 1
skills:
  ...
```
