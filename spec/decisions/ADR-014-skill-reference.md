# ADR-014: Skill Reference in Config (skill vs path)

**Status:** Accepted
**Date:** 2026-07-17

## Context

A skill entry in `agentskills.yml` must tell the tool which skill to install from a remote git repository. asm works with any git repository, and repos have different layouts: a single skill at the root, a `skills/` directory, plugin marketplaces (`plugins/<plugin>/skills/<skill>/`), curated subsets (`skills/.curated/<skill>/`) or anything else. The agentskills specification defines what is inside a skill directory, not where skill directories live in a repository. Two candidate fields emerged:

- `skill` — the skill's name, which the tool looks up in the repository
- `path` — an explicit path to the skill directory within the repo

The tool's stated philosophy is "no magic, everything clearly lined out." The question is how these two fields relate to each other, and how a name is found without guessing.

## Decision

Both `skill` and `path` are valid. At least one must be present. They have distinct semantics and can be combined:

### `skill` only — lookup by name

```yaml
- source: https://github.com/anthropics/skills
  skill: code-reviewer
```

The rule in one sentence: **asm uses the one `SKILL.md` in the repository whose name is `skill`.**

- **Candidates** are all files named exactly `SKILL.md` in the tree of the resolved commit, at any depth, including the root and dot-directories.
- **A skill's name** is the `name` field of its frontmatter. The agentskills specification requires that field and requires it to match the parent directory name. If a `SKILL.md` has no `name`, its name is its directory name, and asm warns. For a `SKILL.md` at the repository root, the directory name is the last path segment of the `source` URL without `.git`.
- **No match** is an error. It names the repository and commit.
- **More than one match** is an error. It lists every matching path and suggests setting `path:`.

The search runs only when a skill is resolved: on `asm add`, on `asm upgrade` and on an install without a lockfile entry. The lockfile records the resolved `path` (ADR-019), so an install from the lockfile never searches. A later upstream change cannot silently move a locked skill.

### `path` only — explicit, zero search

```yaml
- source: https://github.com/some/repo
  path: tools/reviewer
```

The tool goes directly to `tools/reviewer/` and installs the `SKILL.md` it finds there. No search. The installed skill's local name is the skill's name as defined above (unless overridden with `name:`, see below).

Use this when: the name occurs more than once in the repository, or the user wants full explicitness.

### `skill` + `path` — explicit with identity verification

```yaml
- source: https://github.com/some/repo
  skill: code-reviewer
  path: tools/reviewer
```

The tool goes directly to `path` (no search), installs the skill, and then **verifies** that the frontmatter `name` matches `skill`. If they don't match, the tool errors. No silent mismatch.

Use this when: you know the exact location AND want a guarantee the skill is the one you expect. Breaks loudly if upstream restructures or renames the skill — which is the correct behavior for a reproducibility tool.

### The `name` field — local alias (orthogonal, ships in v0.2)

```yaml
- source: https://github.com/anthropics/skills
  skill: code-reviewer
  name: reviewer        # installed and seen by agents as "reviewer"
```

`name` is always optional. It renames the installed skill. It has no effect on how the skill is found and is independent of both `skill` and `path`.

The alias sets two things, which must agree:

- the entry name in each target directory (`.claude/skills/reviewer/`), and
- the `name` field in the installed `SKILL.md` frontmatter.

asm rewrites only the value of the frontmatter `name` (or adds the field if it is missing). Every other byte of the skill stays as published. References to the old name inside the skill's body stay unchanged. The rewritten copy is a derived store object (ADR-017).

**Why the frontmatter must change too.** Agents identify a skill by its frontmatter `name`. Claude Code uses it as the command when it is set, the agentskills client guide keys skills by it, and Codex treats skills with the same `name` as duplicates. The agentskills specification also requires `name` to match the directory name, and clients warn on a mismatch. Renaming only the directory would therefore change nothing the agent shows, leave a collision in place, and add a warning.

Prior art: `npx skills add --rename` (vercel-labs/skills) renames the folder and rewrites the frontmatter `name`. skillshare's `prefixed` naming rewrites it too, but only in copy mode, because its links point at the source. asm links to an immutable derived object, so the alias works in both link modes.

Alternatives rejected: renaming only the directory (no effect, see above), and no alias at all (two skills with the same name could never be installed together).

**v0.1 has no alias.** Two skills with the same name are a validation error (`concepts/install-targets.md`). The alias arrives in v0.2 as an optional key, without a breaking change.

## Summary

| `skill` | `path` | `name` | Behavior |
|---------|--------|--------|----------|
| ✓ | — | — | Find the one SKILL.md named `skill` in the repo; use that name locally |
| ✓ | — | ✓ | Find the one SKILL.md named `skill` in the repo; install as `name` (v0.2) |
| — | ✓ | — | Direct path; use frontmatter name locally |
| — | ✓ | ✓ | Direct path; install as `name` (v0.2) |
| ✓ | ✓ | — | Direct path + verify frontmatter name matches `skill`; use frontmatter name locally |
| ✓ | ✓ | ✓ | Direct path + verify frontmatter name matches `skill`; install as `name` (v0.2) |
| — | — | any | **Invalid** — at least one of `skill` or `path` required |

## Rationale

**Why not path-only?** Forces every user to find and spell out `skills/code-reviewer` instead of `code-reviewer`. The name is what users know from the skill.

**Why not skill-only?** A name can occur twice in one repository, for example a skill and a vendored copy of it. Users then need a way to point at one of them.

**Why a lookup by name, not by location?** The name is the skill's identity in the agentskills specification. Looking it up anywhere in the repository works with every layout, and it is still deterministic: one commit has one answer, or an error. Location-based rules have to guess where skills live and miss real layouts. Cargo resolves git dependencies the same way: it finds the package with the requested name anywhere in the repository.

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
```

The `skill` field does not exist on `localSkill`. Neither does `name`: a local skill is linked directly to its source directory (ADR-017), so asm cannot rewrite its frontmatter without breaking the live development loop. The developer owns that source and renames the skill there. Adding discovery within a local path would be unnecessary complexity — if the path is wrong, it's immediately visible on the local filesystem.

## Discovery scope

The lookup covers the whole repository, with no excluded directories and no configuration. Alternatives considered:

- **Fixed locations** (an earlier version of this ADR: `skills/<skill>/`, then the root). Short to state, but it misses common layouts such as plugin marketplaces and `skills/.curated/`. Every such skill would need `path:`.
- **Broad location lists** ([vercel-labs/skills](https://github.com/vercel-labs/skills#skill-discovery) walks `skills/`, `skills/.curated/`, known agent directories and more). The list grows with the ecosystem, and users have to know it to predict a result.
- **Matching directory names** (skillshare matches the directory basename when a subpath does not exist). It ignores the name the agent actually reads, and the frontmatter can disagree with the directory.
- **Excluding directories** such as `.claude/` or `.agents/` to skip vendored copies. Every exclusion is a rule users must know. A duplicate is reported instead, and `path:` resolves it.

Cost: listing the tree of one commit and reading the frontmatter of each `SKILL.md`. Both are cheap git operations, and they run only when resolving.
