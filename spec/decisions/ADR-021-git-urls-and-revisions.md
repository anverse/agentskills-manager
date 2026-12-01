# ADR-021: Git Source URLs and Revision Selection

**Status:** Accepted
**Date:** 2026-07-19

## Context

Two underspecified corners of git sources:

1. **URL forms.** ADR-002 says `https://` or `ssh://git@…`, but the readme
   used scheme-less forms (`github.com/owner/repo`) and the schema examples
   contained a malformed hybrid (`ssh://git@github.com:obra/superpowers` —
   `ssh://` scheme with an scp-style colon, where a real URL's `:` introduces
   a port).
2. **Selector interaction.** `tag`, `sha`, and `branch` all select a
   revision, but their interaction was only half-stated ("branch ignored when
   sha is set" — silent-ignore semantics that contradict the loud-errors
   philosophy).

## Decision

### Accepted URL forms

`source:` accepts exactly four forms:

| Form | Example |
|------|---------|
| HTTPS | `https://github.com/obra/superpowers` |
| SSH URL | `ssh://git@github.com/obra/superpowers` |
| scp-style SSH | `git@github.com:obra/superpowers` |
| Local repository | `file:///srv/mirrors/superpowers.git` |

- A trailing `.git` is accepted in all forms. For remote forms it makes no
  difference.
- `file://` takes an absolute path to a git repository on this machine. It is
  a full git source: tags, branches and SHAs are pinned and hashed like any
  remote. It serves offline tests (fixture repositories without network) and
  local or air-gapped mirrors. The URL is recorded verbatim, so a lockfile
  with a `file://` source is only reproducible where that path exists. For
  developing a skill in place, without pinning, the local `path:` type
  (ADR-002) remains the tool.
- Bare local paths (`/srv/repo`, `./repo`) are rejected in `source:`. A path
  without `source` is the local skill type (ADR-002), so allowing it here too
  would make one spelling mean two things.
- scp-style is included because it is **what every forge's clipboard
  produces** for SSH — "copy the link and paste it, same as `git clone`" is
  the intended UX. Detection is unambiguous: contains `@` and `:` but no
  `://`.
- The malformed hybrid (`ssh://…host:path`) is rejected with an error showing
  both valid SSH spellings.

**Scheme-less HTTPS (`github.com/owner/repo`) is rejected in v0.1** with an
error suggesting the `https://` form. Defaulting a missing scheme is sugar,
and sugar is the domain of the deferred shorthand syntax (ADR-006) — if it
ever arrives, it arrives there, designed as one coherent surface rather than
leaking in piecemeal. Until then: one rule, no inference, verbatim URLs in the
lockfile.

This amends ADR-002 (which named only `https://` and `ssh://git@…`) and fixes
the schema and example configs.

### Revision selectors: mutually exclusive

`tag`, `sha`, and `branch` are **mutually exclusive — at most one may be
set**. Setting two or more is a validation error naming the conflicting keys.

| `tag` | `sha` | `branch` | Behavior |
|-------|-------|----------|----------|
| — | — | — | HEAD of the default branch; lockfile records resolved `sha` |
| ✓ | — | — | Exact tag (`v1.1.0`) resolved against the repo's tags; lockfile records `tag` + resolved `sha` |
| — | ✓ | — | Exact commit; lockfile records `sha` |
| — | — | ✓ | HEAD of that branch at lock time; lockfile records `branch` + resolved `sha` |
| any two+ | | | **Invalid** — validation error |

- **`tag` names a git tag exactly.** `tag: v1.1.0` matches the tag `v1.1.0`
  and nothing else: no `v`-prefix leniency, no range resolution. An unknown
  tag errors.
- **Why `tag`, not `version`.** All three selectors are literal git terms, the
  same set Cargo uses (`tag`/`branch`/`rev`). The key says what it matches. A
  key named `version` suggests semver handling that v0.1 does not have. It
  would also make the `asm add` flag `--version`, which clashes with
  `asm --version`.
- `branch` **stays** in v0.1: tracking a skill-development branch is a real
  workflow, and exclusivity makes it cheap — it is just a third selector, not
  an interaction matrix.
- In every case the lockfile's `sha` is the single authority for checkout
  (ADR-019); `tag`/`branch` record which selector produced it. `asm
  install` replays SHAs; `asm upgrade` re-resolves the *floating* selectors —
  no-selector (default branch) and `branch` entries move to their latest
  commit, while `tag`/`sha` pins are immutable and only change when the
  manifest is edited.

### Prior art

Mutual exclusivity is the ecosystem convention, precedence is not: Cargo
(`branch`/`tag`/`rev` — specifying more than one is an error), Bundler
(`branch`/`tag`/`ref` — same), Go modules and npm git deps (a single ref
token, so the conflict cannot be expressed). A precedence order (sha >
tag > branch) was considered and rejected: it makes a contradictory
manifest silently mean something, and "no magic" (ADR-014) says contradictions
error.

## Deferred

- **Semver constraints** (`^`, `~`, ranges, `*`). v0.1 pins exact tags only;
  "give me the latest compatible" is a real feature but drags in a constraint
  grammar, a tag-enumeration-and-match resolver, and an `upgrade` that moves
  within a constraint — none of which is needed to ship a reproducible
  installer. Floating to *latest* is already available via no-selector /
  `branch` entries plus `asm upgrade`. If constraints arrive, they get their
  own key, `version:`, as a fourth exclusive selector. `tag:` keeps its exact
  meaning, so no breaking change.

## Consequences

- Schema change: `gitSkill` gains `not`-constraints so validation catches
  selector conflicts at parse time, not install time; `source` examples show
  all four accepted forms; the `tag` example shows an exact tag.
- The readme's scheme-less examples are corrected to full URLs.
- ADR-002 gets an amendment note pointing here.
- If ADR-006 shorthand lands later, scheme-less sources can become valid there
  without conflicting with anything decided here.
