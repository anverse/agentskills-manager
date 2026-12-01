# Concept: Manifest Style and `asm init`

Canonical formatting for `agentskills.yml` and the exact file `asm init`
generates.

## Key order

Parsing is order-independent — any key order is valid per the schema. But
asm-*written* files (from `init` and `add`) follow one canonical order:

1. `version` — always first
2. `lockfile` — if set (and future top-level metadata)
3. `link` — if set
4. `targets`
5. `skills`

Within a target object: `name`, `path`, `link`.

Within a skill entry: `name`, `source`, `skill`, `path`, `version`/`sha`/
`branch`, `targets` — identity first, location second, revision third,
targeting last. `asm add` appends new entries at the end of `skills:` and
never reorders or reformats existing content (ADR-022).

## Empty `skills` is valid

The schema previously required at least one skill (`minItems: 1`). That is
relaxed: `skills:` may be an empty list or empty (only comments → YAML null,
treated as empty). Two reasons:

- `asm init` generates a manifest whose example skill is commented out — it
  must pass `asm validate` as generated.
- `asm remove` of the last skill must not make the manifest invalid.

`asm install` with zero skills succeeds and reports "nothing to install"
(plus reconciliation: previously managed entries are removed as usual).

## `asm init`

Creates `agentskills.yml` in the workdir. If any file in the ADR-008
resolution chain already exists there, `init` errors and names the existing
file — it never overwrites. The generated file:

```yaml
# yaml-language-server: $schema=https://agentskills.io/schema/v1.schema.json
version: 1

# Targets: the directories skills are installed into. Each agent reads
# skills from its own directory; 'default' (.agents/skills/) is the
# cross-agent location most agents read. Full list: asm targets list, or
# docs/targets.md.
targets:
  - default
  # - claude-code
  # - kilo

# Skills to install. Reference: https://github.com/anverse/agentskills-manager#configuration-reference
skills:
  # - source: https://github.com/obra/superpowers
  #   skill: brainstorming
  #   version: v6.1.1
```

Properties of this template:

- **Valid as generated** — `asm validate` passes immediately; `asm install`
  reports nothing to install. First success is one uncomment away.
- `version: 1` pins the current (latest) config schema (ADR-005).
- `targets:` shows the pattern: `default` active, two real alternatives
  (`claude-code`, `kilo`) commented as templates, a pointer to the full list.
- One fully-formed example skill, commented, using a real public repo and the
  common field triple (`source`/`skill`/`version`).
- The `yaml-language-server` header wires up editor autocompletion against
  the published schema `$id` (ADR-003). Until the schema is actually served
  at that URL, editors ignore it silently — the line still documents where
  the schema lives.

`init` takes no flags in v0.1 (no `--targets`, no interactive prompts) —
the template is small enough that editing it *is* the onboarding.
