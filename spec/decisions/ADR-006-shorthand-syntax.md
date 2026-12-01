# ADR-006: Shorthand Skill Syntax

**Status:** Deferred
**Date:** 2026-05-26

## Context

Declaring a skill in longform requires at minimum two fields (`source` and `skill`). A shorthand notation could express common cases in a single string, similar to how npm lets you write `"react": "^18.0.0"`.

Candidate shorthands explored:

```yaml
# URL + path + version in one string
- "ssh://git:github.com/anthropics/skills#skills/code-reviewer@2.1.0"
- "git+ssh://git@git.company.com/skills#private-skill@v1"

# Wildcard: install all skills from a source
- dir: skills/*
- name: "*"
  dir: ./skills
```

## Decision

**No shorthand syntax in v0.1.0.** Longform only.

## Rationale

The exact information a shorthand string needs to encode is not yet clear — it depends on how source types, skill paths, and version constraints stabilize. Designing a shorthand before the longform schema is stable risks locking in a syntax that fights the eventual longform spec.

The ergonomics cost of longform is low: YAML is readable, and most projects will declare a small number of skills. Shorthand saves keystrokes but adds parser complexity and documentation surface.

## Constraint for a future design

A shorthand must not guess where the repository URL ends and the path inside the repository begins. GitLab allows nested groups (`gitlab.com/group/subgroup/repo`), and self-hosted forges use any path depth, so a rule like "the first two segments are owner and repo" breaks on them. skillshare uses rules per forge and still needs an extra `//` separator for SSH URLs. asm supports any git host (goal G2), so the boundary must be explicit in the syntax.

## When to revisit

Once:
1. The longform schema is stable across at least one release cycle
2. There is evidence (usage data, user feedback) that shorthand meaningfully reduces friction for common patterns
