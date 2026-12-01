# ADR-018: Content Hash Algorithm

**Status:** Accepted
**Date:** 2026-07-19

## Context

The lockfile records a per-skill content hash (ADR-009), the store is keyed by
it (`store/sha256-<hex>/…`, ADR-017), and v0.1 acceptance criterion #2 defines
reproducibility over it. Yet no document specifies how the hash is computed.
This is the single most load-bearing algorithm in the tool: once a lockfile
with hashes ships, the algorithm is frozen (changing it invalidates every
committed lockfile).

Prior art examined:

- **Go `dirhash` (H1)** — sha256 of a sorted manifest of
  `<file-hash>  <relative-path>` lines. Simple, platform-independent, proven at
  ecosystem scale (every `go.sum` entry).
- **git tree objects** — git already hashes every directory. But tree SHAs are
  SHA-1 (or SHA-256 depending on repo format), include file modes, and hash
  *blob* content before checkout filters — not the bytes that land on disk.
- **`vercel-labs/skills`** — stores the *GitHub tree SHA* fetched via the
  GitHub Trees API. Provider-bound (breaks for GitLab/self-hosted/ssh-only
  remotes) and verifies nothing about materialized bytes.
- **pnpm** — per-file content addressing with hard links; store integrity via
  cryptographic file hashes.

## Decision

The content hash is a **sha256 tree hash over the materialized skill
directory**, computed as follows:

1. Walk the skill directory. Collect every **regular file**. Refuse with an
   error if any entry is a symlink or other non-regular file (device, socket,
   fifo). `.git` directories are excluded (they are also never materialized).
2. For each file, compute the sha256 of its **raw bytes** (no line-ending or
   encoding normalization).
3. Build a manifest: one line per file,
   `<sha256-hex>  <relative-path>\n` (two spaces), paths relative to the skill
   root using **forward slashes** on all platforms, sorted **bytewise** by
   path.
4. The content hash is the sha256 of the manifest bytes, rendered as
   `sha256-<hex>` — the exact string used both in the lockfile `content` field
   and as the store directory name (ADR-017).

Not part of the hash:

- **File modes / executable bits.** Windows cannot represent them; including
  them would make the same content hash differently per platform.
- **Empty directories.** Like git, only files carry identity. Empty dirs are
  not guaranteed to survive materialization.
- **Timestamps, ownership, xattrs.**

## Line endings and byte fidelity

Hashing raw bytes is only reproducible if every machine materializes the same
bytes. Git's `core.autocrlf` can rewrite LF↔CRLF at checkout, which would give
the same skill a different hash on Windows. Therefore all git operations that
produce hashed content run with checkout filters disabled
(`core.autocrlf=false`, see ADR-020). The bytes committed upstream are the
bytes hashed, stored, and read by agents — on every platform.

File paths are hashed as the UTF-8 byte sequence recorded in git (no Unicode
normalization). For local `path:` skills, path bytes are used as read from the
filesystem; authors who need cross-platform stable hashes for local skills
should avoid non-ASCII filenames (edge case, documented not engineered).

## Rationale

- **dirhash-style over git tree SHA:** hash-what-the-agent-reads is the
  reproducibility promise (criterion #2). A git tree SHA attests what the
  *repo* contains, not what asm *materialized*; it also drags in SHA-1, file
  modes, and provider APIs. Computing our own hash works identically for git
  and local sources and lets `asm diff` verify installed copies offline.
- **Refusing symlinks/non-regular files** keeps the algorithm total and the
  store safe: a symlink inside a skill either escapes the tree (security
  hazard) or is representation-dependent. Skills are content, not filesystem
  structure. This restriction is already assumed by the milestone (v0.0.4).
- **Two-space separator, sorted lines** mirrors `shasum`/Go dirhash — trivially
  reimplementable in a shell one-liner for auditing:
  `find . -type f | sort | xargs sha256sum` gets close enough to debug with.

## Consequences

- The algorithm is frozen once v0.1 lockfiles exist. A future change requires
  a new hash prefix (e.g. `sha256a-`) and a lockfile version bump (ADR-019).
- Executable bits are not preserved as identity; skills that ship scripts must
  not rely on the exec bit surviving installation (agents invoke scripts via
  interpreters anyway).
- Upstream repos whose skills contain symlinks are not installable; the error
  says which file and why.
- Derived objects for aliased skills (ADR-017 §4) are hashed with the same
  algorithm. Their hash is computed locally, never recorded.
- The store verification step in ADR-017 (computed hash == lock `content`) is
  now fully specified.
