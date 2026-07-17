# ADR-001: Project and CLI Naming

**Status:** Accepted
**Date:** 2026-05-13

## Context

The project needed names for: the repository, the distributed package, the CLI binary, and the config filename.

## Decision

| Layer | Name |
|-------|------|
| Repo / package name | `agentskills-manager` |
| CLI binary | `asm` |
| Config filename | `agentskills.yml` |

## Rationale

**`agentskills-manager`** — descriptive, SEO-aligned with the agentskills standard, follows the established `-manager` suffix convention (`package-manager`, `version-manager`). Intentionally boring — infrastructure-adjacent tools win on predictability, not brand.

**`asm`** — initialism of AgentSkills Manager. Three keystrokes, no shift key, reads naturally as a verb subject (`asm install`, `asm add code-reviewer`). Follows the dominant three-letter lowercase pattern for package manager CLIs (`npm`, `gem`, `pip`). No widely-installed binary conflict — the GNU assembler is `as`, not `asm`; NASM is `nasm`.

**`agentskills.yml`** — ecosystem-aligned, maximally discoverable. Single fixed name (see ADR-008 for resolution fallbacks).

## Alternatives considered

| Name | Why rejected |
|------|--------------|
| `skipper` / `skip` / `sk` | Was tied to a planned project rebrand (`agentskipper`) that was abandoned. Carrying a CLI name pointing to a different brand creates a repo/CLI mismatch with no payoff. |
| `ask` | Semantic mismatch — `ask` evokes querying, not declaring and applying. Would also collide for mindshare with "ask an LLM" CLI wrappers. |
| `skillkit` | Already taken by `skillkit.sh`, a competing imperative skill manager in the same problem space. |
| `agentfile` | The Docker analogy was felt as misleading — the tool isn't structurally similar to Docker. |
| `loadout`, `pantry`, `graft`, `mast`, `sage`, etc. | None fit a tool whose identity is deliberately utility-grade. Three-letter initialism communicates "infrastructure, not a brand" better. |
| `skillforge`, `skillcraft`, `skillsmith` | Overused pattern in dev tooling; project owner declined this category explicitly. |
| `as` / `am` / `sm` | `as` collides with GNU assembler. `am` collides with automake. Two letters is too short to carry the initialism unambiguously. |

## Pre-ship checklist

- [ ] `which asm` — confirm no collision on macOS, Ubuntu, Arch
- [ ] `npm view agentskills-manager` — package name available on npm
- [ ] `cargo search agentskills-manager` — crates.io name available (if Rust)
- [ ] GitHub repo `agentskills-manager` — available under the target org

## Versioning contract

After v0.1.0, the CLI command name is public API. It cannot change without a major version bump and a deprecation cycle (old name aliased to new name for at least one major version).
