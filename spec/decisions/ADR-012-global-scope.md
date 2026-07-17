# ADR-012: Global (User-Level) Skill Scope

**Status:** Deferred
**Date:** 2026-07-17

## Context

The agentskills standard supports skills at both project level (`.agents/skills/`, `.claude/skills/`) and user level (`~/.agents/skills/`, `~/.claude/skills/`). A full-featured package manager could manage both scopes.

## Decision

**v0.1.0 manages project-level skills only.** User-level (global) skill management is out of scope.

## Rationale

Project skills are the primary use case: declared in a repo, versioned in git, shared with contributors. User-level skills are personal and machine-local — the reproducibility story (lockfile, committed manifest) doesn't map cleanly to them.

Global scope adds complexity: a separate config location, different install paths, and potential conflicts between user-level and project-level skills for the same agent. Solving this well requires a clear mental model that isn't needed for v0.1.0.

## When to revisit

After v0.1.0 ships, once there is demand for a `asm install --global` or `~/.config/agentskills.yml` workflow.
