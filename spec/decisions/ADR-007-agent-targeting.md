# ADR-007: Per-Skill Agent Targeting

**Status:** Accepted
**Date:** 2026-05-26

## Context

Skills can be installed to multiple agent directories (e.g. `.claude/skills/`, `.cursor/skills/`, `.agents/skills/`). The tool supports a global `agents:` list that sets default targets for all skills, and a per-skill `agents:` override.

An earlier draft required per-skill `agents:` entries to reference agents already declared in the global `agents:` block, erroring out on unknown names (to catch typos).

## Decision

**Per-skill `agents:` lists are fully independent** of the global `agents:` block.

- The global `agents:` block sets the **default** — applied to any skill that doesn't declare its own list.
- A skill with its own `agents:` list uses **only that list**, replacing the global default entirely (no merge).
- Custom agent definitions (name + path) can appear directly inside a per-skill `agents:` entry without a prior global declaration.

## Rationale

The "must reference global list" rule was wrong in practice. If a skill only applies to one specific agent, declaring that agent globally pollutes the defaults for all other skills. Users would have to add explicit `agents:` overrides to every other skill just to suppress the unwanted target — exactly backwards.

Fully independent per-skill lists give users direct control without forcing circular global declarations.

## Consequences

- No cross-validation between per-skill and global agent lists — typos in per-skill agent names are caught at install time, not parse time
- Custom agent definitions can appear at both global and per-skill level independently
- The global list is a default, not a registry — per-skill lists can reference agents not listed globally
