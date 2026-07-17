# ADR-014: Skill Reference in Config (skill vs path)

**Status:** Accepted
**Date:** 2026-07-17

## Context

A skill entry in `agentskills.yml` must tell the tool which skill to install from a remote git repository. Repos have different layouts: some put skills in `skills/`, some in the repo root, some in custom subdirectories. Two candidate fields emerged:

- `skill` — a semantic name that the tool resolves by searching well-known directories
- `path` — an explicit path to the skill directory within the repo

The tool's stated philosophy is "no magic, everything clearly lined out." Name-based discovery feels implicit; path-based resolution is explicit but verbose for the common case. The question is how these two fields relate to each other.

## Decision

Both `skill` and `path` are valid. At least one must be present. They have distinct semantics and can be combined:

### `skill` only — convention-based resolution

```yaml
- source: https://github.com/anthropics/skills
  skill: code-reviewer
```

The tool searches for a `SKILL.md` with `name: code-reviewer` in the frontmatter, looking in:
1. `skills/code-reviewer/`
2. The repo root

First match wins. If not found, the tool errors with a clear message listing where it looked.

This covers the 90% case: repos that follow the agentskills convention. It is not "magic" — the search order is short, fixed, and documented here. Users can memorize it in one sentence: *"looks in `skills/<name>/`, then root."*

### `path` only — explicit, zero search

```yaml
- source: https://github.com/some/repo
  path: tools/reviewer
```

The tool goes directly to `tools/reviewer/` and installs the `SKILL.md` it finds there. No search. The installed skill's local name comes from the `name:` field in that SKILL.md's frontmatter (unless overridden with `name:`, see below).

Use this when: the repo has a non-standard layout, the user wants full explicitness, or to satisfy the "no magic" preference.

### `skill` + `path` — explicit with identity verification

```yaml
- source: https://github.com/some/repo
  skill: code-reviewer
  path: tools/reviewer
```

The tool goes directly to `path` (no search), installs the skill, and then **verifies** that the frontmatter `name` matches `skill`. If they don't match, the tool errors. No silent mismatch.

Use this when: you know the exact location AND want a guarantee the skill is the one you expect. Breaks loudly if upstream restructures or renames the skill — which is the correct behavior for a reproducibility tool.

### The `name` field — local alias (orthogonal)

```yaml
- source: https://github.com/anthropics/skills
  skill: code-reviewer
  name: reviewer        # installed locally as "reviewer"
```

`name` is always optional. It controls only what the skill is called after installation. It has no effect on how the skill is found. It is independent of both `skill` and `path`.

## Summary

| `skill` | `path` | `name` | Behavior |
|---------|--------|--------|----------|
| ✓ | — | — | Search `skills/<skill>/` then root; use frontmatter name locally |
| ✓ | — | ✓ | Search `skills/<skill>/` then root; install as `name` |
| — | ✓ | — | Direct path; use frontmatter name locally |
| — | ✓ | ✓ | Direct path; install as `name` |
| ✓ | ✓ | — | Direct path + verify frontmatter name matches `skill`; use frontmatter name locally |
| ✓ | ✓ | ✓ | Direct path + verify frontmatter name matches `skill`; install as `name` |
| — | — | any | **Invalid** — at least one of `skill` or `path` required |

## Rationale

**Why not path-only?** Forces every user to spell out `skills/code-reviewer` instead of `code-reviewer`. Punishes the 90% case for the sake of the 10%.

**Why not skill-only (discovery)?** Conflicts with the "no magic" philosophy for users who want full explicitness. Also doesn't handle repos with non-standard layouts.

**Why allow both together?** It's the "strict mode" — I know where it is AND I want a loud error if upstream surprises me. Useful for teams with high reproducibility requirements. Adding it costs nothing in the schema and avoids a "how do I pin more strictly?" FAQ.

**Why is `name` separate from `skill`?** They answer different questions. `skill` identifies the skill in the *remote repo*. `name` is the skill's *local identity* after installation. Collapsing them would mean users can't install two skills with the same upstream name under different local aliases.

## Distinguishing skill types

No explicit `type: git|local` field is needed in the config. The presence of `source` is the natural discriminator:

- `source:` present → git skill
- `source:` absent, `path:` present → local skill

There is no ambiguity: `source` only makes sense for a remote git URL, and a local skill has nothing to put there. Adding a `type` field would be redundant and bloat every entry.

The lockfile is a different story — it is machine-generated so verbosity is fine. The lockfile records `type` explicitly (`"type": "git"` / `"type": "local"`) to make each entry self-describing for diffing and auditing across runs.

## Local skills are simpler

The `skill`/`path` split described above applies only to git-sourced skills, where there are two distinct concerns: the remote repo (`source`) and where inside that repo to look (`skill` or `path`).

Local skills have no remote. The user is already on the filesystem and knows exactly where the skill lives. There is nothing to discover and no ambiguity to resolve. `localSkill` therefore takes only a single locator field: `path`, pointing directly at the skill directory.

```yaml
- path: ../my-skills-repo/skills/code-reviewer   # direct, no search
  name: reviewer                                  # optional local alias
```

The `skill` field does not exist on `localSkill`. Adding discovery within a local path would be unnecessary complexity — if the path is wrong, it's immediately visible on the local filesystem.

## Discovery scope (v0.1.0)

Search is intentionally limited to two locations:
1. `skills/<skill>/`
2. Repo root (`./`)

The [vercel-labs/skills CLI](https://github.com/vercel-labs/skills#skill-discovery) uses a much broader search — it walks `skills/`, `skills/.curated/`, `skills/.experimental/`, all known agent directories, and more. That breadth makes sense for an interactive imperative tool, but for a declarative config it adds unpredictability: the same `skill: code-reviewer` entry could resolve differently depending on what directories happen to exist in the repo.

`asm` deliberately limits discovery to two locations to keep the resolution rule short enough to remember without consulting the docs. Users who need to reach a skill outside these two locations have `path:` as an explicit escape hatch — no further discovery breadth is needed.

This is not configurable in v0.1.0. Expanding the search scope is deferred until there is a real use case that can't be served by `path:`.
