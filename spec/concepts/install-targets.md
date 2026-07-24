# Concept: Install Target Resolution

How agent lists become filesystem directories, how duplicates collapse, and
what the user sees. Complements ADR-007 (targeting semantics) and ADR-017
(materialization); referenced by ADR-019/022 for name uniqueness.

## From agent entries to target directories

For each skill, the effective agent list is: the skill's own `agents:` if
present, else the global `agents:`, else `[default]` (ADR-007). Each entry
resolves to a `(codename, directory)` pair:

1. **Custom definition** (`name` + `path`) → its declared path. A custom
   definition whose `name` matches a built-in codename **overrides** the
   built-in for this manifest — the user knows their agent's actual layout
   better than asm's registry; the override is visible in plan output.
2. **String codename** → looked up in the built-in registry.
   `docs/supported-agents.md` is the **source of truth** for the registry;
   the Go table is generated from / checked against it, and `asm agents list`
   prints it.
3. **Unknown codename** → error at plan time (before any filesystem change),
   listing close matches and pointing at `asm agents list`. (ADR-007 places
   this at install time rather than parse time; "plan time" is the earliest
   moment the full effective list exists.)

Directories are project-relative (to the workdir, ADR-015), normalized with
the platform's separators.

## De-duplication by resolved path

Many codenames intentionally map to the same directory — `default`, `cursor`,
`codex`, `github-copilot`, and others all resolve to `.agents/skills/`.
Targets are de-duplicated by **normalized resolved path**: each `(skill,
directory)` pair is materialized at most once, no matter how many agent names
point at that directory.

De-duplication is silent in execution but **explicit in output** (below), so
users learn that `agents: [default, cursor]` is one directory, not two.

## Installed-name uniqueness

The installed name (alias or upstream name, ADR-014) is the entry name in
agent directories, the lockfile key (ADR-019), and the `remove`/`upgrade`
identifier (ADR-022). Therefore: **two manifest skills may not share an
installed name** — even if their agent lists are disjoint. Checked by
`asm validate`; error suggests `name:` aliasing. Global uniqueness (rather
than per-directory) keeps the identifier unambiguous everywhere it is used.

## Plan output shows the mapping

`asm install` / `--dry-run` group actions by resolved directory and show
which agent names collapsed into it:

```
.agents/skills/          (default, cursor)
  + brainstorming        v6.1.1        install
  ~ tdd                  v1.0.2 → v1.1.0  update
.claude/skills/          (claude-code)
  + brainstorming        v6.1.1        install
.my-agent/skills/        (my-agent — custom)
  + tdd                  v1.1.0        install

Summary: 4 to install, 1 to update, 0 to remove.
```

The `(names…)` annotation is the de-duplication made visible: the user sees
exactly which directory each agent receives, and that shared paths are
written once. Overridden built-ins are marked (`claude-code — custom path`).

## Conflicts

- **Unmanaged entry in the way** — an existing non-asm entry occupies an
  installed name in a target directory: error, never overwrite (ADR-023).
- **Same directory from global and per-skill lists** — fine; dedup applies
  per skill after the effective list is computed.
