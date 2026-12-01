# Concept: Install Target Resolution

How target lists become filesystem directories, how duplicates collapse, and
what the user sees. Complements ADR-007 (targeting semantics) and ADR-017
(materialization); referenced by ADR-019/022 for name uniqueness.

## From target entries to directories

For each skill, the effective target list is: the skill's own `targets:` if
present, else the global `targets:`, else `[default]` (ADR-007). Each entry
resolves to a `(name, directory)` pair:

1. **Object entry with `path`** → its declared path. An entry whose `name`
   matches a built-in **overrides** the built-in path for this manifest — the user knows their agent's actual layout
   better than asm's registry; the override is visible in plan output.
2. **String name, or object entry without `path`** → looked up in the
   built-in registry.
   `docs/targets.md` is the **source of truth** for the registry;
   the Go table is generated from / checked against it, and `asm targets list`
   prints it.
3. **Unknown name** → error at plan time (before any filesystem change),
   listing close matches and pointing at `asm targets list`. Plan time is
   the earliest moment the full effective list exists. An object entry with
   an unknown name and no `path` gets the same error.

Each target also resolves its materialization (ADR-017): `link: copy` on the
entry, else the top-level `link`, else the machine default. CLI flags and
`ASM_LINK` take precedence over both.

Directories are project-relative (to the workdir, ADR-015), normalized with
the platform's separators.

## De-duplication by resolved path

Many built-in names intentionally map to the same directory — `default`,
`cursor`, `codex`, `github-copilot`, and others all resolve to
`.agents/skills/`. Targets are de-duplicated by **normalized resolved path**:
each `(skill, directory)` pair is materialized at most once, no matter how
many target names point at that directory.

De-duplication is silent in execution but **explicit in output** (below), so
users learn that `targets: [default, cursor]` is one directory, not two.

## Installed-name uniqueness

The installed name (alias or upstream name, ADR-014) is the entry name in
agent directories, the lockfile key (ADR-019), and the `remove`/`upgrade`
identifier (ADR-022). Therefore: **two manifest skills may not share an
installed name** — even if their target lists are disjoint. Checked by
`asm validate`; the error names both sources. In v0.1 there is no alias, so
the user keeps one of the two skills. From v0.2 the error suggests a `name:`
alias (ADR-014). Global uniqueness (rather
than per-directory) keeps the identifier unambiguous everywhere it is used.

## Plan output shows the mapping

`asm install` / `--dry-run` group actions by resolved directory and show
which target names collapsed into it:

```
.agents/skills/          (default, cursor)
  + brainstorming        v6.1.1        install
  ~ tdd                  v1.0.2 → v1.1.0  update
.claude/skills/          (claude-code — copy)
  + brainstorming        v6.1.1        install
.my-agent/skills/        (my-agent — custom)
  + tdd                  v1.1.0        install

Summary: 4 to install, 1 to update, 0 to remove.
```

The `(names…)` annotation is the de-duplication made visible: the user sees
exactly which directory each target name resolves to, and that shared paths are
written once. Overridden built-ins are marked (`claude-code — custom path`),
and so are directories materialized by copy (`claude-code — copy`).

## Conflicts

- **Different `link` for one directory** — two target names resolve to the
  same directory but only one requests `link: copy`: error at plan time,
  naming both entries. One directory has one materialization.
- **Unmanaged entry in the way** — an existing non-asm entry occupies an
  installed name in a target directory: error, never overwrite (ADR-023).
- **Same directory from global and per-skill lists** — fine; dedup applies
  per skill after the effective list is computed.
