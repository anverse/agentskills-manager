# ADR-017: Store and Materialization

**Status:** Accepted
**Date:** 2026-07-19

## Context

Skills are installed into one or more agent directories (`.claude/skills/`,
`.agents/skills/`, `.cursor/skills/`, …). ADR-016 decided "symlink on Unix, copy
on Windows" — but it never defined **what the symlink points at**. There is no
named "real copy" of a skill anywhere in the spec. The moment a skill targets
several targets (ADR-007), or the same skill is used across several projects,
that gap forces a choice: duplicate the skill into every agent directory, or
give it a single home that the agent directories reference.

Two facts make the single-home option cheap:

- ADR-009 already computes and records a per-skill **content hash** in the
  lockfile. That hash is a ready-made content-addressed identity.
- v0.0.5 already introduces a per-user cache directory for cloned git repos.

This ADR defines the substrate: where the one real copy of a skill lives, and
how agent directories reference it. It is inspired by pnpm's global
content-addressable store (one physical copy of every file, projects link in)
and by the `vercel-labs/skills` placement model (a canonical location that
agent-specific directories link into).

## Decision

### 1. Content-addressed store (global, per-user)

A single per-user store holds the one real copy of every resolved skill.

- **Location:** `~/.cache/agentskills/store/`, honoring `$XDG_CACHE_HOME`.
  Co-located with the git clone cache from v0.0.5 (`~/.cache/agentskills/`).
- **Layout:** `store/sha256-<hex>/<skill-name>/`
  - `sha256-<hex>` is the ADR-009 content hash — the store key and authority on
    identity.
  - `<skill-name>` is the skill's name as stored in that object's `SKILL.md`
    (ADR-014: frontmatter `name:`, else its directory name) —
    content-intrinsic, so it lives inside the hashed tree and every consumer
    of that hash derives the identical leaf. For an upstream object that is
    the upstream name; for a derived object (§4) it is the alias.
- **Immutable.** Written once via staging → verify (computed hash MUST equal the
  lockfile `content`) → atomic rename into place. Read-only thereafter. A
  mismatch aborts (poisoned source or rewritten tag).
- **Deduplicated.** Each resolved git skill is stored exactly once; identical
  content across projects and agents shares one physical copy.
- **Local `path:` skills are not admitted to the store.** Agent directories link
  directly to the user's source directory, preserving the live development loop
  that is the entire reason `path:` exists (ADR-002). Their content hash is
  still recorded in the lockfile for `diff`/verification.

**Why the `/<skill-name>/` leaf instead of linking the hash dir directly:** it
makes the store legible to a human operator — `ls` the store and you see *what*
each hash resolves to without reading files — and it is a safety hatch. Skill
identity in the agentskills standard rides on the SKILL.md frontmatter `name:`,
so a hash-named directory is normally fine; but any agent that identifies a
skill by its resolved directory *basename* would otherwise read the skill's name
as `sha256-…`. The frontmatter-name leaf defends against that without the store
having to know which agents do it.

### 2. Materialization

For each `(skill, target)` pair, the skill is materialized into the target
directory as a reference to its store path (or, for local skills, to the
source directory).

- **The target directory is always a real directory.** `.claude/skills/`,
  `.agents/skills/`, etc. are created as ordinary directories.
- **Only the per-skill entry is a link.** `.claude/skills/<installed-name>` →
  `store/sha256-…/<installed-name>/`. Without an alias, the installed name is
  the upstream name and the link points at the upstream object. With an
  ADR-014 `name:` alias, it points at the derived object (§4), whose leaf and
  frontmatter both carry the alias. Entry name, store leaf and frontmatter
  `name` always agree, as the agentskills specification requires.
- **Never symlink the skills root itself.** Claude Code's discovery glob
  (`skills/**/SKILL.md`) does not descend into a *symlinked parent directory* —
  a documented, repeatedly-regressed breakage. Per-skill symlinks, by contrast,
  are officially supported ("a `<skill-name>` entry … can be a symlink to a
  directory elsewhere on disk; Claude Code follows the symlink and reads
  SKILL.md from the target") and are the established ecosystem convention
  (`vercel-labs/skills`).

Updating a skill is a matter of repointing its link at the new store path.

### 3. Symlink vs copy

There are exactly two materialization strategies: **symlink** (into the store)
and **copy** (real files in the agent directory). Reflink/hardlink are merely
cheaper copies and are deferred (see below).

The governing asymmetry: **copy is always satisfiable; symlink is not.** Every
platform and filesystem can copy; symlinking can be forbidden (Windows without
Developer Mode/admin) or unhelpful (a deployment that ships only the project
directory, where a link into `~/.cache` dangles). Copy is therefore the
dominant, safe representation; symlink is an optimization a machine *offers*.

**Resolution rule:** per target directory, the **first layer that sets
`copy` or `symlink` decides**; `auto` means "no preference" and passes to the
next layer. If no layer decides, the default applies. The capability veto
always wins: a machine that cannot symlink copies.

Layers, highest precedence first:

1. **Capability** — cannot symlink (e.g. Windows without privilege) → copy.
2. **CLI flag** — `--copy` / `--link=copy|symlink|auto`.
3. **Env var** — `ASM_LINK=copy|symlink|auto`.
4. *(deferred)* **Machine-local config** — a per-machine persistent preference.
5. **Target `link`** — `link: copy` on a target entry (ADR-007).
6. **Manifest `link`** — top-level `link: copy`, for every target.
7. **Default** — symlink where supported, else copy.

The manifest layers are one-directional: they accept only `copy`. They may
request a self-contained install, but may **never force symlink**, since
symlink is not portable. Requesting copy is always reproducible because every
machine can honor it. `auto` is not a manifest value: under the rule above it
would mean the same as leaving the key out.

The manifest offers `link` **globally and per target, not per skill.** The
reasons to copy come from the consumer of a directory, not from a skill: an
agent that does not follow symlinked skill entries, a sandbox or container
that mounts only the project directory, a target directory that is committed
or shipped. skillshare draws the same line (mode per target, none per
skill).

**Materialization strategy is resolved per machine at install time. It is
never recorded in the lockfile.** The manifest can only ask for copy, which
every machine can honor. The lockfile pins *content*; each machine picks its
*representation*. This is what keeps ADR's reproducibility
promise intact across a mixed fleet: the bytes an agent reads are identical
whether they arrived by symlink or copy.

**v0.1 ships:** capability auto-detection, `--copy`/`--link` flag, `ASM_LINK`
env, and the manifest `link: copy` (global and per target). That covers the
machine case (Windows), the run/deployment case (CI, Docker) and the
declarative project case. The deferred machine-local layer slots in without a
breaking change.

### 4. Derived objects for aliased skills (v0.2)

A skill with an ADR-014 `name:` alias needs its frontmatter `name` rewritten,
but store objects are immutable and shared. The alias therefore produces a
**derived object**:

1. Admit the upstream object as usual (verified against the lockfile
   `content`).
2. Copy it to staging and rewrite only the value of the frontmatter `name:` in
   `SKILL.md` to the alias (or add the field if it is missing). All other
   bytes stay identical.
3. Hash the result with the ADR-018 algorithm and admit it as
   `store/sha256-<derived>/<alias>/`, immutable like any object.

Target directory entries point at the derived object, by symlink or copy.
The derivation is a pure function of the upstream content and the alias, so
every machine produces the same bytes and the same hash. The lockfile does
not record the derived hash (ADR-019). Two projects with the same alias for
the same skill share one derived object, and the upstream object is never
modified.

## Deferred

- **Built-in copy defaults per agent.** asm will **not** maintain a table of
  which agents handle symlinks. Agents run in many versions; a symlink bug in
  one version is transient, and asm is not an agent-bug tracker. The user
  knows which agents and versions they run and sets `link: copy` on that
  target.
- **Store garbage collection and GC roots.** The store is a cache under
  `~/.cache` and may grow unbounded in v0.1. An `asm gc` with a roots registry
  is deferred.
- **Reflink/hardlink materialization.** Cheaper copies (CoW reflink on
  Btrfs/XFS/APFS; hardlink on same-filesystem). Skills are a handful of small
  files, so the payoff is negligible against the added cross-filesystem
  caveats. Deferred.

## Consequences

- **ADR-016 is amended** (see that ADR): its symlinks now target the store, and
  copy is a first-class mode selectable everywhere — not only the Windows
  fallback.
- The store key **reuses the ADR-009 content hash** — no new hashing concept is
  introduced.
- Cross-project and cross-agent deduplication for git skills is a property of
  the layout, not a separate feature.
- Skill identity relies on SKILL.md frontmatter `name:` (the agentskills
  standard); the `/<name>/` store leaf is a defensive alias, not the source of
  identity.
- Windows installs and self-contained/cloud deployments converge on copy mode,
  yielding self-contained agent directories with no external dependency.
- Reproducibility (v0.1 acceptance criterion #2) is defined over *content*, not
  filesystem representation: symlink vs copy may legitimately differ per
  machine while installs remain byte-identical in what the agent reads.
