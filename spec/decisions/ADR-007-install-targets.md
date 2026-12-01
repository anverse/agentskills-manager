# ADR-007: Install Targets

**Status:** Accepted
**Date:** 2026-05-26

## Context

Skills can be installed into several directories (`.agents/skills/`,
`.claude/skills/`, `.cursor/skills/`, …). The manifest needs a way to name
those directories, set a default set for all skills, and override that set for
a single skill. Three questions arise: what to call the concept, what shape the
declaration takes, and how the global and per-skill declarations relate.

## Decision

### Terminology: targets

A **target** is a named directory that asm installs skills into. The manifest
key is `targets:`, the CLI flag is `--targets`, and `asm targets list` prints
the built-in targets.

Built-in targets are named after the agent that reads the directory
(`claude-code`, `cursor`, `goose`). `default` is the cross-agent location
`.agents/skills/`. The built-in list lives in `docs/targets.md`.

### Shape: a list

`targets:` is a list. Each entry is either a built-in name or an object:

```yaml
targets:
  - default
  - name: claude-code       # built-in with a setting
    link: copy
  - name: my-agent          # custom target
    path: .my-agent/skills/
```

The object form has `name`, `path` and `link`:

- A **custom target** has a name that is not built in and requires `path`.
- A **built-in name** needs no `path`. A `path` overrides the built-in
  directory for this manifest.
- `link: copy` requests copy materialization for this target (ADR-017).

Target names within one list must be unique. A duplicate is a validation
error.

### Global default, independent per-skill override

- The global `targets:` list is the **default** for every skill that declares
  no list of its own. Without a global list, the default is `[default]`.
- A skill with its own `targets:` list uses **only that list**. It replaces the
  global default entirely, with no merge.
- A per-skill list accepts the same entries as the global one, including
  custom definitions. It does not need to reference targets declared globally.

## Rationale

**Why "targets", not "agents".** asm never talks to an agent. It writes files
into a directory, and the entry names that directory. "Agent" is ambiguous: it
can mean a product, a harness or a model, and several agents also call their
subagent files "agents" (`.claude/agents/`). A key named `agents:` in a skills
manifest can be read as "install these agents". "Target" names what the entry
is, a destination. It holds for custom paths, for harnesses and for a future
user-level scope (ADR-012). Built-in names stay product names, so
`targets: [default, claude-code]` still reads clearly.

**Why a list, not a map.** skillshare keys its targets by name in a map. That
fits there: every target carries settings (`path`, `mode`, `include`,
`exclude`), and every skill goes to every target. In asm most entries are
built-in names with nothing to configure, and the global declaration is only
the default value of the per-skill field. A map would cost three things:

- Built-ins would need empty values (`claude-code:` with nothing after it).
- A map entry would mean both "defined" and "on by default". A custom target
  used by one skill only would then be installed for every skill.
- The global key would be a map, the per-skill key a list. One concept would
  have two shapes.

The list keeps one shape at both levels, fits on one line for built-ins, and
maps 1:1 to `--targets a,b`. The uniqueness a map gives for free is one
validation rule.

**Why per-skill lists are independent.** An earlier draft required per-skill
entries to reference targets declared globally, to catch typos. That rule was
wrong in practice. If a skill applies to one target only, declaring that
target globally makes it the default for every other skill. Users would then
add overrides to all other skills just to suppress it.

## Consequences

- No cross-validation between per-skill and global lists. An unknown built-in
  name is an error at plan time, before any filesystem change
  (`concepts/install-targets.md`).
- A custom target used by several skills, but not globally, is defined in each
  of them. YAML anchors can remove the repetition.
- Resolution from names to directories, de-duplication by resolved path and
  plan output are specified in `concepts/install-targets.md`.
