# ADR-019: Lockfile Schema

**Status:** Accepted
**Date:** 2026-07-19

## Context

ADR-009 fixed the lockfile's filename, location, and format (JSON) but not its
contents. The milestone references fields (`type`, `content`, resolved SHAs)
that exist nowhere in the spec. The lockfile needs a defined schema before
v0.0.4 can write one.

Prior art: Cargo records resolved facts only (no constraints — the manifest
holds intent); npm keys entries by name in an object; `vercel-labs/skills`
(lockfile v3) keys skills by name, sorts alphabetically, and deliberately omits
timestamps to reduce merge conflicts.

## Decision

### Shape

```json
{
  "lockfileVersion": 1,
  "skills": {
    "brainstorming": {
      "type": "git",
      "source": "https://github.com/obra/superpowers",
      "skill": "brainstorming",
      "path": "skills/brainstorming",
      "tag": "v6.1.1",
      "sha": "0877baec7eeb7d1a61706b4981af6fdbbde09023",
      "content": "sha256-9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
    },
    "reviewer": {
      "type": "local",
      "path": "../my-skills/code-reviewer",
      "skill": "code-reviewer",
      "content": "sha256-2c26b46b68ffc68ff99b453c1d30413413422d706483bfa0f98a5e886266e7ae"
    }
  }
}
```

`skills` is an **object keyed by the installed name** (the ADR-014 `name:`
alias, or the upstream frontmatter name if no alias). Installed names are
unique per manifest (see `spec/concepts/install-targets.md`), so the map is
total; keys are written sorted lexicographically.

**The alias is the key, not a field.** Because the installed name *is* the map
key, there is no separate `name`/alias field inside an entry — storing it twice
would let the two disagree. (`skill` is different: it is the *upstream*
frontmatter name / store leaf, not the local alias.)

**`content` is always the upstream hash.** For an aliased skill (v0.2), the
installed bytes differ from upstream in the frontmatter `name` only (ADR-014,
ADR-017 §4). The lockfile records the upstream hash, which verifies the fetch.
The derived hash is a pure function of `content` and the alias, so asm
recomputes it instead of storing it.

**Renames need no special handling.** Changing `name:` in the manifest changes
the map key, so reconciliation sees the old key as orphaned and the new key as
missing: it unlinks the old target-dir entry and links the new one. Nothing is
re-fetched: the upstream object is reused and only a new derived object is
written locally. There is no need to detect "this is a rename" as distinct from
a remove-plus-add.

### Fields

Common:

| Field | Meaning |
|-------|---------|
| `type` | `"git"` or `"local"` — self-describing entries (ADR-014) |
| `skill` | Upstream skill name (ADR-014: frontmatter `name:`, else directory name) — the store leaf (ADR-017) |
| `content` | ADR-018 tree hash, `sha256-<hex>` |

Git entries additionally:

| Field | Meaning |
|-------|---------|
| `source` | Repository URL, verbatim from the manifest |
| `path` | **Resolved** repo-relative skill directory — recorded even when found via `skill` search, so resolution is auditable and replay needs no search |
| `sha` | Resolved commit, 40-hex. Always present; the authority for checkout |
| `tag` | Resolved tag — present only when the manifest used `tag:` |
| `branch` | Branch name — present only when the manifest used `branch:` |

Local entries additionally:

| Field | Meaning |
|-------|---------|
| `path` | Filesystem path, verbatim from the manifest |

Deliberately **not** recorded:

- **Constraints** (`^2.0.0`) — the manifest holds intent, the lockfile holds
  resolution (Cargo model).
- **Targets / materialization strategy** — runtime, per-machine (ADR-017).
- **Timestamps** — churn without information; every save would dirty the file
  (`vercel-labs/skills` learned this).

### Versioning

`lockfileVersion` is a monotonic integer starting at `1`, **independent of the
config schema version** (ADR-005). The two evolve for different reasons — a new
config convenience does not change what resolution must record, and a hash
algorithm change (ADR-018) does not change the config. Same rules as ADR-005:
breaking change → bump, older tool versions refuse newer lockfiles with a clear
"upgrade asm" error.

The field is named `lockfileVersion`, not `version`, on purpose (npm's
`package-lock.json` uses the same name). It makes the file self-identifying,
and — since the config's top-level key is `version` meaning *config* schema
generation — a bare `version` here would read as if it mirrored that. It does
not: the two counters move independently, so they carry different names.

### Determinism

The lockfile must be byte-stable for unchanged input: sorted keys, 2-space
indent, LF line endings, trailing newline, no floats. Two machines resolving
the same manifest to the same SHAs produce byte-identical lockfiles.

### Machine-readable schema

`spec/schema/lock.v1.schema.json` (JSON Schema 2020-12) is the source of truth
for the lockfile structure, alongside the config schema. Same evolution rule:
breaking changes produce `lock.v2.schema.json`, never edits.

## Consequences

- v0.0.4 has a complete definition of what to write.
- Keying by installed name makes lockfile diffs readable in review: a tag
  bump is a two-line diff under a stable key.
- Recording resolved `path` for git skills means `asm install` from a lockfile
  never re-runs discovery — search happens only at lock time
  (`add`/`upgrade`/first install), replay is exact.
- The `tag`/`branch` fields mirror the manifest's selector (ADR-021), which
  makes drift between manifest intent and locked state detectable by `asm diff`.
