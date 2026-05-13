# SPEC: Naming

This document captures the naming decisions for the project — repo name, package name, CLI command, and config filename — along with the rationale and the alternatives that were considered and rejected.

## Decisions

| Layer | Name | Notes |
|-------|------|-------|
| Repo (launch) | `agentskills-manager` | SEO-aligned with the agentskills standard |
| Repo (future) | `agentskipper` | Reserved for post-traction rename; domains available |
| Package name | `agentskills-manager` | Matches launch repo name |
| CLI command (primary) | `skipper` | Memorable, has metaphor vocabulary |
| CLI command (alias) | `sk` | Two letters, no semantic collision |
| Config filename (primary) | `agentskills.yml` | Aligned with the standard, max discoverability |
| Config filename (alt) | `skillkit.yml` | Supported but not default; rejected as primary due to existing `skillkit.sh` |

## Rationale

### Why `agentskills-manager` for the repo

The project launches into a space where a standard (`agentskills`) is gaining attention but no canonical declarative tool exists. People searching for "agentskills" should find this repo. A descriptive name with the standard's keyword in it does that work for free, without requiring brand recognition the project doesn't yet have.

The name is intentionally boring — `agentskills-manager` reads as "the thing that manages your agentskills." Boring tools win in infrastructure-adjacent ecosystems because users want predictability before personality.

The `-manager` suffix follows established convention (`package-manager`, `version-manager`, `dependency-manager`). It signals scope without overpromising.

### Why `skipper` / `skip` for the CLI

The repo name optimizes for discovery (read once). The CLI optimizes for ergonomics (typed daily). These are different constraints and should produce different names. Precedent: `python-pip` → `pip`, `homebrew` → `brew`, `kubernetes` → `kubectl` (often aliased to `k`).

`skipper` was chosen because:

- **Metaphor vocabulary** — a skipper captains a ship. The agent is the ship, skills are the cargo, the spec is the manifest, the lockfile is the cargo log. This vocabulary extends naturally into docs and error messages.
- **Connects loosely to Docker without copying it** — Docker took the cargo metaphor (containers); we take the captain. Same maritime universe, different angle.
- **Gender-neutral** — sidesteps the "manager" ambiguity entirely. Skippers can be anyone.
- **Memorable** — single word, easy to say, has personality.
- **Future-aligned** — when the repo eventually renames to `agentskipper`, the CLI is already in lockstep.

`sk` is the recommended short alias:

- **Two letters, fast to type, no shift keys**
- **No semantic collision** — unlike `skip`, which reads as the verb "skip" and could be misread as "skip the plan"
- **Likely free on standard dev machines** (verify with `which sk` before final shipping; note that `sk` is the Slovak locale code, which may surface in some contexts)

If `sk` collides on a target system, the full `skipper` (7 chars) is the fallback — still short enough for daily use.

Documentation and examples use the full `skipper` name throughout for clarity. The `sk` alias is mentioned once in the install section and otherwise left for users to discover.

### Why `agentskills.yml` for the config

Same reasoning as the repo name: SEO and ecosystem alignment beat brand novelty at zero users. People who already understand the agentskills standard should immediately recognize the config format.

`skillkit.yml` is supported as an alternative for users who prefer the future-facing name, but it's not the default. If both files exist, the tool errors out — silent precedence in config resolution is a bug magnet.

### Why `agentskipper` for the future repo name

When the project gains traction and no longer needs the SEO crutch, `agentskipper` becomes the natural rebrand:

- Aligns with the CLI (`skipper`/`skip`), eliminating the repo/CLI mismatch
- Carries the maritime metaphor at the project level, not just the CLI level
- Domains (`.dev`, `.sh`, etc.) verified available at the time of this spec
- Standalone name — doesn't depend on the agentskills standard's continued naming dominance

The rename is non-breaking: GitHub redirects old repo URLs, and the package can be republished under both names during a transition period.

## Alternatives considered and rejected

### `skillkit`

- **Why considered:** Clean, descriptive, "kit" suggests bundle of tools.
- **Why rejected:** Already taken by `skillkit.sh` — an imperative skill package manager. Same problem space, similar enough name to cause confusion. Even though our declarative angle differs, sharing a name with a competing tool in the same space is a non-starter.

### `agentfile`

- **Why considered:** Strong Dockerfile parallel, future-proof beyond skills.
- **Why rejected:** User feedback — the Docker association was felt as misleading rather than helpful. The tool isn't structurally similar to Docker, and inviting that comparison sets wrong expectations.

### Metaphor-driven names (`loadout`, `pantry`, `graft`, `outfit`, `wardrobe`, `apothecary`, etc.)

- **Why considered:** Memorable brand, vocabulary-rich for docs.
- **Why rejected:** None of them clicked for the project owner. Worth noting that `loadout` and `graft` were strong candidates that may resurface in future tooling within the ecosystem.

### Crafting/forging names (`skillforge`, `skillcraft`, `skillsmith`)

- **Why considered:** Strong verb energy, evokes deliberate creation.
- **Why rejected:** Felt overused in the dev tooling space. Project owner specifically declined this category.

### Latin/abstract names (`agentry`, `opus`, `corpus`)

- **Why considered:** Distinctive, classy, ownable.
- **Why rejected:** Too distant from the problem space; users wouldn't intuit what the tool does from the name alone.

### Two-letter CLIs (`as`, `am`, `sm`)

- **Why considered:** Maximum brevity.
- **Why rejected for primary CLI:** `as` collides with the GNU assembler, `am` with automake. `sm` doesn't read as anything memorable. `sk` was chosen as the alias instead — equally short, more obviously tied to "skipper."

### `skip` as CLI alias

- **Why considered:** Three letters, reads as a natural verb.
- **Why rejected:** Semantic collision — "skip plan" reads in plain English as "don't run the plan," which is the opposite of intent. `sk` avoids the ambiguity.

### Ops-flavored alternatives to "manager" (`-mgr`, `-ctl`, `-keep`, `-ward`, `-steward`)

- **Why considered:** Avoids the gendered reading of "manager."
- **Why rejected:** Solved differently — by switching from "manager" framing entirely to the skipper metaphor at the CLI layer. The repo keeps `-manager` for SEO; the CLI sidesteps the issue.

## Naming hygiene checklist

Before final ship, verify:

- [ ] `npm view agentskills-manager` — package name available
- [ ] `pip index versions agentskills-manager` — PyPI name available
- [ ] `cargo search agentskills-manager` — crates.io name available (if Rust-based)
- [ ] `which sk && which skipper` — no collisions on macOS, Ubuntu, Arch
- [ ] GitHub repo `agentskills-manager` — available under target org
- [ ] GitHub repo `agentskipper` — available for future rename
- [ ] Domains: `agentskipper.dev`, `agentskipper.sh` — verified available

## Versioning of this spec

This naming spec is not load-bearing — names can change without breaking users until v1.0. After v1.0, CLI command renames require a deprecation cycle (old name aliased to new name for at least one major version).