# ADR-023: Installed-Entry Ownership and Reconciliation Safety

**Status:** Accepted
**Date:** 2026-07-19

## Context

Reconciliation (v0.0.4: "add missing, remove orphaned") and `asm remove` both
delete entries from agent skills directories. But those directories are
**shared space**: users hand-place skills there, other tools write there, and
agents ship their own content. In symlink mode a managed entry is
recognizable; in copy mode (Windows, CI, `--copy`) a managed skill directory
is byte-for-byte indistinguishable from a hand-placed one. Without an
ownership rule, "remove orphaned" can silently delete a user's un-committed
hand-written skill — the worst bug a package manager can have.

## Options considered

**A. Provenance-based ownership (chosen).** An entry is managed iff asm can
prove it put it there, derived from what's on disk plus the store/lockfile. No
new artifacts.

**B. Local state file** (pnpm's `node_modules/.modules.yaml` model). Instead of
*inferring* ownership from what's on disk, asm would *record* what it did: a
side file listing every entry it materialized. Conceptually it is a receipt for
the install.

What it would hold — one record per materialized `(agent-dir, entry)`:

- the entry path (`.claude/skills/reviewer`),
- how it was materialized (`symlink` vs `copy`),
- what it points at / was copied from (store path `sha256-…/code-reviewer`, or a
  local source path),
- the `content` hash at write time,
- which manifest skill produced it.

Where it would live and what it buys:

- **Disambiguates the copy edge case.** Ownership no longer needs a hash-match
  against the store — asm knows a copy is its own because the receipt says so.
  A user's hand-copied-but-byte-identical directory is *not* in the receipt, so
  it is correctly seen as unmanaged (the one case provenance-from-disk gets
  wrong; see "Accepted edge case" below).
- **Cheaper reconciliation.** Classifying a copy becomes a lookup, not a
  tree-hash of every installed skill on every run.
- **Detects external tampering.** If the receipt says "symlink → store X" but
  disk shows a real directory, something outside asm changed it — asm can report
  that precisely instead of guessing.

Why it is **deferred, not chosen**:

- **It is another file in shared space.** Put it in `.agents/` or `.claude/` and
  it sits *inside* a skills directory an agent scans — it risks being read as
  content, and raises "commit it or gitignore it?" (commit → merge conflicts and
  churn; gitignore → gone on fresh clone, so it can't be authoritative there).
  Put it under `~/.cache` instead and it is per-machine: a freshly cloned
  project has no receipt, so first `install` must fall back to provenance
  anyway.
- **It can lie.** The moment a user moves or deletes a file by hand, the receipt
  and reality disagree — and a receipt asm trusts over disk is now a source of
  wrong deletions. Provenance-from-disk (option A) reads reality every run and
  is self-correcting by construction.
- **It is redundant for the common case.** With symlinks (the Unix default),
  ownership is already unambiguous from the link target — the receipt earns its
  keep only in copy mode, which is exactly where the "another file to keep in
  sync" cost is least welcome (CI, Docker, Windows).

So the state file is a precision/perf *optimization* over provenance, not a
different authority. It can be layered on later without a format break: asm
would consult the receipt when present and fall back to provenance when absent,
so old installs and fresh clones keep working.

**C. Whole-directory ownership** (asm owns the skills root, everything not in
the manifest is deleted): how npm treats `node_modules`. **Rejected** — agent
skills dirs are explicitly shared with humans and other tools; asm is a guest,
not the landlord.

## Decision

**asm only ever deletes or replaces entries it can prove it installed.**

An entry `<dir>/<name>` in an agent skills directory is **managed** when:

1. It is a **symlink** whose target resolves into the asm store
   (`~/.cache/agentskills/store/…`, ADR-017), **or** to the source path of a
   local skill declared in the current manifest or present in the lockfile; or
2. It is a **real directory** (copy mode) whose ADR-018 tree hash equals the
   `content` of a current lockfile entry, the derived hash of an aliased entry
   (ADR-017 §4), **or** matches an object present in the store (covering copies of previously-locked versions — the store keeps
   old objects, no GC in v0.1).

Everything else is **unmanaged** and inviolable:

- Reconciliation's "remove orphaned" step removes **only managed** entries
  that no longer correspond to a manifest skill.
- If an unmanaged entry occupies a name asm needs to install, asm **errors**
  (stating the path and why it won't touch it) — it never overwrites. The
  user deletes or renames by hand; a `--force` override is deferred until
  demand exists.
- A managed **copy that was hand-edited** no longer hashes to any known
  content → it has become unmanaged. asm warns ("was managed, has local
  modifications, left in place") and treats the name as occupied. This is the
  loud, safe reading: modification is a claim of ownership by the user
  (consistent with ADR-011's rejection of local modification — the fix
  belongs upstream or in a local `path:` skill).
- Dangling symlinks into the store (purged cache) are managed by rule 1 and
  are repaired or removed freely (v0.0.8 already requires this).

## Accepted edge case

A user who hand-copies a skill that is byte-identical to a store object will
have that entry classified as managed (rule 2) — asm may replace or remove
it. Nothing unique can be lost: the content is by definition available from
the store/lockfile. This is the price of zero state files, and it is paid only
in the exact case where it costs nothing.

## Consequences

- "Remove orphaned" is precisely scoped: manifest ∖ disk is installed,
  managed-disk ∖ manifest is removed, unmanaged-disk is never touched.
- `asm remove` and `asm diff` use the same managed/unmanaged classification —
  `diff` reports unmanaged entries occupying expected names as conflicts, not
  drift.
- Copy-mode reconciliation costs one tree-hash per installed skill per run —
  negligible for skill-sized trees (the hash exists anyway for drift
  detection).
- The classification rule must be implemented once and shared by `install`,
  `remove`, and `diff` (single source of truth in the engine).
