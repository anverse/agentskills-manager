# ADR-013: Command Surface

**Status:** Accepted
**Date:** 2026-05-13

## Context

The tool's primary commands need names. An early draft of the spec used Terraform-style `plan` / `apply`. The README (the canonical user-facing document, and the most up to date) uses npm-style `install` / `install --dry-run`. These carry different mental models.

## Decision

Use **npm-style command naming** as defined in the README:

| Command | What it does |
|---------|--------------|
| `asm init` | Create a new `agentskills.yml` |
| `asm install` | Install/update skills to match the manifest and lockfile |
| `asm install --dry-run` | Preview what `install` would change without touching the filesystem |
| `asm add <skill>` | Add a skill to the manifest and install it |
| `asm remove <skill>` | Remove a skill from the manifest and uninstall it |
| `asm upgrade [skill]` | Refresh lockfile to latest matching versions |
| `asm validate` | Check that the manifest is well-formed |
| `asm diff` | Show drift between installed skills and the lockfile |
| `asm agents list` | List built-in agent definitions and their install paths |

The Terraform-style `plan` and `apply` commands are **not used**.

## Rationale

`asm install` aligns with the package manager mental model (npm, Cargo, pip) rather than the infrastructure provisioning model (Terraform, Pulumi). Skills are dependencies, not infrastructure resources — the package manager analogy fits better and is more familiar to the target audience.

`install --dry-run` cleanly communicates preview behavior without a separate `plan` subcommand. Fewer top-level commands means less to learn.

The `diff` command is kept (matches both ecosystems and has a clear, universal meaning).

## Consequences

- `dev`, `freeze`, and `fork` are not part of the v0.1.0 command surface (see ADR-011)
- Concept.md described `plan`/`apply` — that document is superseded by this ADR and the README
