# ADR-004: Config File Format

**Status:** Accepted
**Date:** 2026-07-17

## Context

The tool needs a human-editable config file. Candidate formats: YAML, JSON, TOML.

## Decision

Use **YAML** as the config file format.

## Rationale

- Easier to read and write than JSON for typical config shapes (lists, nested maps)
- Supports inline comments — useful for explaining version constraints and source choices
- More widely known in the target audience than TOML
- JSON is more verbose and prohibits comments
- TOML adds no meaningful advantage here

JSON and TOML support may be added later based on demand; YAML is the v0.1.0 default and the only supported format at launch.
