# ADR-009: Lockfile Format and Naming

**Status:** Accepted
**Date:** 2026-07-17

## Context

The tool needs a lockfile to pin exact installed versions (commit SHAs, content hashes) for reproducibility. Decisions needed: filename, location, and file format.

## Decision

- **Filename:** `agentskills.lock`
- **Location:** same directory as the `agentskills.yml` config file
- **Content format:** JSON
- **Extension:** `.lock` (not `.lock.json`)

If a custom config filename is used, the lockfile name mirrors it (e.g. `.agentskills.yml` → `.agentskills.lock`). A custom lockfile path can be set via `lockfile:` in the config.

## Rationale

**Filename mirroring the config** (`agentskills.yml` → `agentskills.lock`) makes the pair self-evident. Keeping them co-located follows npm (`package.json` / `package-lock.json`), Cargo (`Cargo.toml` / `Cargo.lock`), etc.

**JSON content:** widely supported for programmatic parsing, unambiguous, easy to diff. YAML adds unnecessary parsing complexity for a machine-generated file.

**`.lock` extension (not `.lock.json`):** conventional (Cargo, Bundler, CocoaPods all use `.lock`). The lockfile is a tool internal — users rarely open it directly, so editor JSON detection via extension matters less. `.lock` is more concise and signals "this is a lockfile" more clearly than `.lock.json`.

## Consequences

- `agentskills.lock` should be committed to version control alongside `agentskills.yml`
- Editors won't auto-highlight the lockfile as JSON without configuration; acceptable given it's a tool internal
