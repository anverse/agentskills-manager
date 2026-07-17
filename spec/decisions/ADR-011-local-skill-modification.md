# ADR-011: Per-Project Skill Modification

**Status:** Rejected
**Date:** 2026-07-17

## Context

Skills fetched from remote sources are installed as-is. An earlier draft of the spec described a layered modification model for projects that need to tweak an upstream skill:

- **Layer 0:** Use as-is
- **Layer 1:** Config-level overrides (skill exposes tunable parameters via frontmatter)
- **Layer 2:** File overlays (replacement files in `overrides/<skill-name>/`)
- **Layer 3:** Patches (generated unified diffs in `patches/<skill-name>.patch`)
- **Layer 4:** Fork (copy skill into `skills/<skill-name>/`, rewrite spec to point locally)

This was accompanied by dedicated commands: `asm dev <skill>`, `asm freeze <skill>`, `asm fork <skill>`.

## Decision

**Per-project skill modification is not implemented in v0.1.0.** Install-and-use (Layer 0) is the only supported path.

## Rationale

In practice, skills are mostly installed and used verbatim. The modification use case is real but rare at this stage of the ecosystem — the overhead of designing and implementing overlay/patch/fork mechanics correctly outweighs the benefit for a v0.1.0 tool.

The layered modification architecture is sound, but it added significant surface area (new commands, new directory conventions, conflict-resolution semantics) without a proven user demand signal.

## When to revisit

If user feedback consistently identifies local modification as a blocker. The fork pattern (Layer 4) is the simplest to implement and the most natural escape hatch — it could ship independently of the other layers if demand is confirmed.
