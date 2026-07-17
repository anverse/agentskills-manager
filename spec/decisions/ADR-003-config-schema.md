# ADR-003: Config Validation Schema

**Status:** Accepted
**Date:** 2026-07-17

## Context

The tool needs machine-readable schema for `agentskills.yml` to support validation in CI, editor autocompletion, and documentation generation.

## Decision

The canonical schema for `agentskills.yml` is a **JSON Schema (draft 2020-12)** document. Schema files live in `spec/schema/` and are named by version: `v1.schema.json`, `v2.schema.json`, etc. Breaking changes produce a new file rather than modifying an existing one.

## Rationale

- JSON Schema 2020-12 is the current stable draft with broad tooling support (editors, validators, linters)
- Schema files can be referenced from YAML via the `yaml-language-server` comment for editor autocompletion in VS Code, IntelliJ, etc.
- Language-agnostic — any implementation can use existing validators
- 2020-12 avoids legacy `$ref` and `definitions` quirks of older drafts

## Consequences

- `spec/schema/v1.schema.json` is the single source of truth for config structure
- Editors can be pointed at it via:
  ```yaml
  # yaml-language-server: $schema=./spec/schema/v1.schema.json
  ```
- When config schema changes, the schema file is updated and the `version` integer in the config is bumped (see ADR-005)
