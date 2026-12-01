# ADR-022: `asm add` / `asm remove` Argument Grammar

**Status:** Accepted
**Date:** 2026-07-19

## Context

ADR-013 names `asm add <skill>` and `asm remove <skill>` but never defines
what `<skill>` is on the command line, how tag/targets/path are expressed
when adding, or what identifies a skill for removal.

## Decision

The CLI grammar is a **1:1 mirror of the manifest keys** — every flag is a
config field with the same name and semantics. No shorthand parsing in v0.1.

### `asm add`

```bash
# git skill: positional source URL + flags mirroring ADR-014/021 fields
asm add <source-url> --skill <name> [flags]
asm add <source-url> --path <repo-path> [flags]

# local skill: no source URL, --path is a filesystem path (ADR-014)
asm add --path <local-dir> [flags]
```

| Flag | Manifest key | Notes |
|------|--------------|-------|
| positional | `source:` | Any ADR-021 URL form; presence ⇒ git skill |
| `--skill` | `skill:` | Convention search / identity verification (ADR-014) |
| `--path` | `path:` | Repo-relative (git) or filesystem path (local) |
| `--name` | `name:` | Local alias, git skills only (ADR-014, v0.2) |
| `--tag` | `tag:` | Exact tag; exclusive with `--sha`/`--branch` (ADR-021) |
| `--sha` | `sha:` | Exact commit |
| `--branch` | `branch:` | Branch to track |
| `--targets` | `targets:` | Comma-separated or repeated; per-skill override (ADR-007) |

Examples:

```bash
asm add https://github.com/obra/superpowers --skill brainstorming --tag v6.1.1
asm add git@github.com:anthropics/skills --skill code-reviewer --name reviewer --targets claude-code
asm add --path ../my-skills/tdd --targets default,claude-code
```

Behavior: validate flags (same rules as `asm validate`, including ADR-021
selector exclusivity and ADR-014 "at least one of `--skill`/`--path`" for git
sources), resolve the skill, **append the entry to the manifest**, update the
lockfile, install. If resolution fails, the manifest is not touched. Adding a
skill whose installed name already exists in the manifest is an error
(`remove` it first, or from v0.2 use `--name`).

Manifest edits preserve the user's file: comments, ordering, and formatting of
existing entries are retained (YAML round-tripping via node-level editing);
new entries are appended to the end of `skills:` in canonical key order
(`spec/concepts/manifest-style.md`).

### `asm remove`

```bash
asm remove <installed-name>
```

The argument is the **installed name** — the `name:` alias if set, otherwise
the skill's upstream name. This is the same identifier used as the lockfile
key (ADR-019), the agent-directory entry (ADR-017), and `asm upgrade [skill]`.
One identifier everywhere; it is unique per manifest by construction
(`spec/concepts/install-targets.md`), so removal is never ambiguous. Unknown
names error and list the installed names from the manifest.

Behavior: drop the manifest entry, drop the lockfile entry, unlink the
per-skill entry from every target dir (ADR-013/017; the store object
stays).

## Rationale

- **Explicit flags first, sugar later.** `vercel-labs/skills` uses the same
  shape (`npx skills add <url> --skill find-skills`), so the pattern is
  already familiar in this ecosystem. When ADR-006 shorthand is un-deferred,
  it can occupy the positional slot (`asm add owner/repo@v1`) without breaking
  the flag grammar — flags always win over inference.
- **Mirroring config keys makes `add` teachable for free:** the `--help` text
  documents the manifest, and anything expressible in the manifest is
  expressible on the CLI (no capability gap that forces hand-editing).
- **Removal by installed name** matches user intent ("remove the thing called
  `reviewer` in my skills dir") and avoids URL-matching ambiguity when one
  repo provides several skills.

## Consequences

- Requires a comment-preserving YAML editor (Go: `yaml.v3` node API) — worth
  it; clobbering user comments on every `add` is unacceptable.
- `asm upgrade [skill]` adopts the same installed-name identifier (v0.0.6).
- ADR-013's table stays accurate; this ADR defines the argument semantics it
  left open.
