# ADR-008: Config Filename Resolution

**Status:** Accepted
**Date:** 2026-05-26

## Context

The tool needs to locate the config file in a project directory. Options are: a single fixed filename, or a priority-ordered resolution chain of candidate names (as [Taskfile](https://taskfile.dev/) does).

## Decision

`asm` looks for config files in the following **priority order**, stopping at the first match:

1. `agentskills.yml`
2. `agentskills.yaml`
3. `.agentskills.yml`
4. `.agentskills.yaml`
5. `.agents/skills.yml`
6. `.agents/skills.yaml`

If none are found, `asm` exits with an error.

The following generic names are **not** supported:
- `skills.yml` / `skills.yaml` / `.skills.yml` / `.skills.yaml`

## Rationale

Supporting `.yaml` alongside `.yml` is a low-cost courtesy — both extensions are valid YAML and commonly used.

A dot-prefixed variant (`.agentskills.yml`) lets projects keep the config out of directory listings if they prefer.

`.agents/skills.yml` aligns with the cross-agent standard directory, useful for projects that co-locate config with their skills dir.

The generic `skills.yml` names are excluded: too short, too likely to collide with other tooling, and they don't communicate which tool owns the file. The `agentskills`-prefixed variants handle the brevity vs. clarity trade-off well enough.

## Consequences

- Users can use any listed name; the tool resolves deterministically by the priority order above
- Projects using a non-standard name must pass it explicitly via a flag (flag design TBD)
