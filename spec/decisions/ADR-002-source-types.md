# ADR-002: Source Types (v0.1.0)

**Status:** Accepted
**Date:** 2026-05-26

## Context

Skills can originate from different source types: remote git repositories, HTTP artifact URLs, local filesystem paths, or a centralized registry. The tool needs to declare which sources it supports in v0.1.0.

## Decision

v0.1.0 supports exactly **two source types**:

1. **Git** — remote repositories via `https://` or `ssh://git@…` URLs. Supports version tags, branch names, and commit SHAs.
2. **Local** — a path on the local filesystem, for developing a skill in-repo before pushing.

All other source types (HTTP artifacts, registry, OCI) are out of scope for v0.1.0.

## Rationale

**Git** covers the majority of published skills, requires no centralized infrastructure, works with every git hosting provider, and supports SSH for private repos.

**Local** is needed for the skill development inner loop: a developer working on a skill needs to point `asm` at the local directory before the skill has been pushed to a remote. Without this, every iteration requires committing and pushing.

KISS — two source types dramatically reduces the v0.1.0 parser and installer scope.

## Consequences

- No support for plain HTTP artifact download (tarball, zip)
- No central registry — sources are always explicit URLs or local paths
- SSH users must configure their own keys; the tool does not manage credentials

## Schema shape

Source type is discriminated by key:
- `source: https://…` or `source: ssh://git@…` → git
- `path: ./local/dir` → local (distinct key, avoids overloading `source` with local paths)

The exact key name for local skills (`path` vs `local` vs `dir`) is reflected in the JSON Schema (`spec/schema/v1.schema.json`).

## Update (ADR-021)

ADR-021 defines the accepted git URL forms precisely: `https://` URLs,
`ssh://` URLs, scp-style `git@host:path` (what forges produce for SSH
clones), and `file://` URLs for local repositories (offline tests and
mirrors). Scheme-less HTTPS sources are rejected in v0.1. It also defines the
`tag`/`sha`/`branch` selector semantics (mutually exclusive).
