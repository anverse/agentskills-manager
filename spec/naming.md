# SPEC: Naming

This document captures the naming decisions for the project — repo name, package name, CLI command, and config filename — along with the rationale and the alternatives that were considered and rejected.

The project has a **fixed scope and a fixed name**. There is no planned rebrand and no transitional aliasing. `agentskills-manager` is the project; `asm` is the CLI. That's the end state.

## Decisions

| Layer | Name | Notes |
|-------|------|-------|
| Repo | `agentskills-manager` | SEO-aligned with the agentskills standard |
| Package name | `agentskills-manager` | Matches the repo name |
| CLI command | `asm` | Three letters, matches the project initials, fast to type |
| Config filename | `agentskills.yml` | Aligned with the standard, max discoverability |

## Rationale

### Why `agentskills-manager` for the repo and package

The project lives in a space where a standard (`agentskills`) is gaining attention but no canonical declarative tool exists. People searching for "agentskills" should find this repo. A descriptive name with the standard's keyword in it does that work for free, without requiring brand recognition the project doesn't yet have.

The name is intentionally boring — `agentskills-manager` reads as "the thing that manages your agentskills." Boring tools win in infrastructure-adjacent ecosystems because users want predictability before personality.

The `-manager` suffix follows established convention (`package-manager`, `version-manager`, `dependency-manager`). It signals scope without overpromising.

### Why `asm` for the CLI

The repo name optimizes for discovery (read once). The CLI optimizes for ergonomics (typed daily). These are different constraints and should produce different names. Precedent: `python-pip` → `pip`, `homebrew` → `brew`, `kubernetes` → `kubectl`, `node-package-manager` → `npm`.

`asm` was chosen because:

- **Initialism of the project name** — `AgentSkills Manager` → `asm`. The mapping is obvious in retrospect, which is what good initialism CLIs feel like (`npm`, `gem`, `pip`).
- **Three keystrokes, no shift, no awkward bigrams** — fast on QWERTY and Dvorak alike.
- **Follows the package-manager naming tradition** — three-letter lowercase initialism is the dominant pattern for this category of tool.
- **Reads naturally as a verb subject** — `asm apply`, `asm plan`, `asm add code-reviewer` all parse cleanly.
- **No alias needed** — three characters is already short enough that a one- or two-letter alias adds confusion rather than ergonomics. The CLI ships as `asm` and only `asm`.

### Collision with `asm` (assembler)

The most visible existing use of `asm` in dev contexts is as shorthand for *assembly language* (file extensions like `.asm`, the GNU `as` assembler, MASM, NASM). This is a real but contextual collision:

- There is no widely installed CLI literally named `asm` on standard developer machines. The GNU assembler is `as`, not `asm`. NASM is `nasm`. MASM is `ml` / `ml64`.
- Users invoking `asm` from a shell are not, in practice, going to be confused about whether they meant to invoke an assembler — assembler workflows almost universally go through a build system, not a bare `asm` invocation.
- The collision is at the level of *concept association*, not actual binary path conflict. Acceptable trade-off given the strength of the initialism match.

Naming hygiene check (`which asm`) should still confirm no collision on the maintainer's target platforms before final ship.

### Why `agentskills.yml` for the config

Same reasoning as the repo name: SEO and ecosystem alignment beat brand novelty at zero users. People who already understand the agentskills standard should immediately recognize the config format.

A single config filename is supported. No alternative names, no fallback resolution chain — silent precedence between config files is a bug magnet, and a project with a fixed scope has no reason to carry multiple names for the same file.

## Alternatives considered and rejected

### `skipper` / `skip` / `sk`

- **Why considered:** Memorable, metaphor-rich (skipper captains a ship, agent is the ship, skills are cargo). Originally selected as the primary CLI name.
- **Why rejected:** The "skipper" framing was tied to an intended future rebrand of the project itself (`agentskipper`). With the project now committed to staying `agentskills-manager` as a standalone, fixed-scope tool, carrying a CLI name that points at a different brand creates a repo/CLI mismatch with no payoff. `asm` matches the project name directly.

### `ask`

- **Why considered:** Three letters, easy to type, memorable.
- **Why rejected:** Semantic mismatch — `ask` evokes querying or asking a question, which is not what the tool does. The tool declares, plans, and applies. It would also collide for mindshare with the broader category of "ask an LLM" CLI wrappers, setting wrong expectations.

### `skillkit`

- **Why considered:** Clean, descriptive, "kit" suggests bundle of tools.
- **Why rejected:** Already taken by `skillkit.sh` — an imperative skill package manager. Same problem space, similar enough name to cause confusion. Sharing a name with a competing tool in the same space is a non-starter.

### `agentfile`

- **Why considered:** Strong Dockerfile parallel.
- **Why rejected:** The Docker association was felt as misleading rather than helpful. The tool isn't structurally similar to Docker, and inviting that comparison sets wrong expectations.

### Metaphor-driven names (`loadout`, `pantry`, `graft`, `outfit`, `wardrobe`, `apothecary`, `mast`, `pin`, `sage`)

- **Why considered:** Memorable brand, vocabulary-rich for docs.
- **Why rejected:** None of them clicked as a fit for a tool whose scope and identity are deliberately boring/utility-grade. A three-letter initialism communicates "this is infrastructure, not a brand" more honestly.

### Crafting/forging names (`skillforge`, `skillcraft`, `skillsmith`)

- **Why considered:** Strong verb energy, evokes deliberate creation.
- **Why rejected:** Overused in the dev tooling space. Project owner specifically declined this category.

### Latin/abstract names (`agentry`, `opus`, `corpus`)

- **Why considered:** Distinctive, ownable.
- **Why rejected:** Too distant from the problem space; users wouldn't intuit what the tool does from the name alone.

### Two-letter CLIs (`as`, `am`, `sm`)

- **Why considered:** Maximum brevity.
- **Why rejected:** `as` collides directly with the GNU assembler binary. `am` collides with automake. `sm` doesn't read as anything memorable. Two letters is also too short to carry the initialism of `agentskills-manager` unambiguously.

### Ops-flavored suffixes (`-mgr`, `-ctl`, `-keep`, `-ward`, `-steward`)

- **Why considered:** Avoids the gendered reading of "manager" in the repo name.
- **Why rejected:** Solved differently — the CLI doesn't carry the `-manager` suffix at all, and "manager" in the repo name reads as the established neutral conventional term (cf. `package-manager`, `version-manager`).

## Naming hygiene checklist

Before final ship, verify:

- [ ] `npm view agentskills-manager` — package name available on npm
- [ ] `pip index versions agentskills-manager` — PyPI name available (if Python-based)
- [ ] `cargo search agentskills-manager` — crates.io name available (if Rust-based)
- [ ] `which asm` — no collision on macOS, Ubuntu, Arch
- [ ] GitHub repo `agentskills-manager` — available under the target org

## Versioning of this spec

This naming spec is load-bearing for v1.0. After v1.0, the CLI command name is part of the public contract and cannot be changed without a major version bump and a deprecation cycle (old name aliased to new name for at least one major version).
