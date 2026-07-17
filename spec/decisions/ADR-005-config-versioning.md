# ADR-005: Config Schema Versioning

**Status:** Accepted
**Date:** 2026-07-17

## Context

The config schema will evolve as the agentskills ecosystem matures. Whether to embed a schema version in the config file is a classic trade-off: it adds a field users must supply but enables clean migrations.

This was an open question as of 2026-05-26 ("Maybe for..."). Finalized July 2026.

## Decision

The config file **must** include a top-level `version` integer field. The initial version is `1`.

```yaml
version: 1
```

## Rationale

The agentskills landscape is moving fast. Without versioning, any breaking schema change either silently misparsed old files or required a flag day for all users simultaneously. A `version` field lets the tool detect the schema generation at parse time and give a clear error or trigger migration logic.

The extra burden on users (one integer field) is low. Precedent: Taskfile, Docker Compose, GitHub Actions all embed a version header.

Keeping it simple: a single monotonic integer counter, not semver or URI-based schema references.
