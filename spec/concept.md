# SPEC: Concept

This document captures the conceptual foundation of `agentskills-manager` — what problem it solves, what differentiates it from existing tools, and the architectural decisions that follow from those goals.

## Problem statement

The [agentskills](https://agentskills.org) standard defines a portable format for AI agent capabilities. A growing ecosystem of skill repositories has emerged, alongside imperative installers like `npx skills` that fetch skills on demand.

Imperative installation has well-known limitations:

- **No reproducibility across machines or time** — running the same install command at different times produces different results as upstream skills evolve.
- **No declarative source of truth** — the project's required skills are implicit, scattered across shell history or onboarding docs.
- **No safe local modification** — users who tweak installed skills lose their changes on the next install, and there's no diff to review.
- **No batch operations** — adding, updating, or auditing skills happens one command at a time.

These are the same problems that drove infrastructure tooling away from imperative scripts toward declarative tools (Terraform, Nix, Pulumi, AWS SAM, OpenTofu, etc.). `agentskills-manager` brings that pattern to the agentskills ecosystem.

## Core concept

A project declares its skill requirements in a single config file (`agentskills.yml`). A CLI command reconciles the installed state with the declared state, writing a lockfile to pin exact versions for reproducibility.

The mental model has three layers:

1. **Spec** (`agentskills.yml`) — what skills the project needs, with version constraints. Human-edited, committed to git.
2. **Lock** (`agentskills.lock`) — what skills are actually installed, with exact versions and content hashes. Tool-generated, committed to git.
3. **Install** (e.g. `.claude/skills/`) — the materialized skills on disk. Tool-managed, gitignored, treated as regeneratable.

This separation mirrors the `package.json` / `package-lock.json` / `node_modules` pattern from npm, but with the additional discipline that the install directory is fully owned by the tool.

## Differentiators vs. `npx skills` / similar

| Dimension | `npx skills` (imperative) | `agentskills-manager` (declarative) |
|-----------|---------------------------|--------------------------------------|
| Source of truth | Shell history | `agentskills.yml` |
| Reproducibility | None | Lockfile |
| Onboarding | "Run these 12 commands" | `skip apply` |
| Drift detection | None | `skip diff` |
| Updates | Per-skill, manual | Batched, reviewable |
| Modifications | Lost on reinstall | First-class (overrides/patches/forks) |

## Handling local modifications

A pure declarative model breaks the moment users want to tweak a skill — and they will. The tool provides a layered approach in increasing order of commitment:

### Layer 0: Use as-is

Install the skill, accept the upstream behavior. Lockfile pins the version. No local state beyond the lockfile.

### Layer 1: Config-level overrides

Skills can opt into exposing tunable parameters by declaring them in their `SKILL.md` frontmatter. Users set those parameters in `agentskills.yml` under the skill's `config` block, and the tool substitutes the values at install time.

This layer is only available when the skill author explicitly supports it. Most skills today don't, so for those skills users skip directly to overlays or patches.

Example skill frontmatter declaring config:

```markdown
---
name: code-reviewer
config:
  strictness:
    type: string
    enum: [low, medium, high]
    default: medium
---
```

Example user spec consuming it:

```yaml
skills:
  - name: code-reviewer
    config:
      strictness: high
```

The exact frontmatter schema and substitution syntax is TBD and will be defined in a separate spec once the agentskills standard's position on configurable skills is clearer.

### Layer 2: File overlays

Users drop modified files in a tracked `overrides/<skill-name>/` directory. On `apply`, the tool installs the base skill, then copies overlays on top. Overlays are versioned by the user.

**Pros:** Simple mental model, no patch tooling needed, works for whole-file replacements.
**Cons:** Doesn't gracefully handle upstream changes to the same file (overlay always wins, even if upstream improved).

### Layer 3: Patches

For surgical edits, the tool generates a unified diff stored at `patches/<skill-name>.patch`. On `apply`, the base skill is installed and the patch applied on top.

**Workflow:**
```
skip dev <skill>     # copies skill into a writable scratch location
# edit files freely
skip diff <skill>    # shows current changes vs. upstream
skip freeze <skill>  # turns scratch changes into a committed patch file
```

**Pros:** Surgical, survives minor upstream changes, breaks loudly on conflicts (which is correct — forces re-review).
**Cons:** Conflicts when upstream changes the patched lines. By design.

### Layer 4: Fork

When changes outgrow patches, promote the skill to a local package:

```
skip fork <skill>
```

This copies the skill into `skills/<skill-name>/` and rewrites the spec entry to point at the local path. From there, the skill is owned by the project.

## Drift visibility

The key insight that ties the modification layers together: **drift is only a problem if it's invisible**.

By making every modification explicit (config block, overlay file, patch file, or forked directory), drift becomes a tracked, reviewable feature rather than a reproducibility hazard. A reviewer looking at a PR can immediately see "this project diverges from upstream skill X in these specific ways."

## Install directory contract

The install directory (e.g. `.claude/skills/`) is treated as **fully tool-owned and regeneratable**. Users never edit it directly. `skip apply` may wipe and rebuild it from scratch.

This contract is what enables deterministic builds: the install state is always a pure function of `(spec, lock, overrides, patches, forked-skills)`.

## Multi-agent targeting

Different AI agents read skills from different filesystem locations:

| Agent | Skills directory |
|-------|------------------|
| Claude Code | `.claude/skills/` (project), `~/.claude/skills/` (user) |
| Cursor | `.cursor/skills/` and `.agents/skills/` (project), `~/.agents/skills/` (user) |
| Other agentskills-compatible | `.agents/skills/` (cross-agent default) |

Crucially, agents that read multiple directories **merge** them rather than picking one — there's no clobbering risk in installing to multiple locations simultaneously.

The tool's targeting model has three levels:

### Level 1: Default (no declaration)

Skills install to `.agents/skills/` only. Works for Cursor and any agentskills-compatible tool. Doesn't reach Claude Code, which only reads `.claude/skills/`.

### Level 2: Global agent declaration

Users add an `agents:` block to `agentskills.yml` listing target agents by name. The tool installs each skill to every targeted agent's directory.

```yaml
agents:
  - claude-code
  - cursor
```

The tool ships with built-in definitions for known agents. The list grows as the ecosystem evolves.

### Level 3: Custom agent definitions

For agents the tool doesn't know about, users define them inline or in a separate `agents.yml`:

```yaml
agents:
  - claude-code
  - name: my-custom-agent
    skills_dir: .myagent/skills
    user_skills_dir: ~/.myagent/skills
```

This makes the tool extensible without requiring upstream changes for every new agent.

### Per-skill targeting

Individual skills can opt into a subset of the globally declared agents:

```yaml
skills:
  - name: cursor-only-helper
    source: ...
    agents: [cursor]
```

Per-skill `agents:` must reference agents declared in the global `agents:` block — otherwise the tool errors out (catches typos and prevents silent misconfiguration).

### Why this matters

Without explicit targeting, users get one of two failure modes:

- **Install to one location** — works for one agent, silently invisible to others on the same project.
- **Install to all known locations always** — clutters projects with directories users don't want and creates confusion about which agent "owns" the project.

The declarative model lets users state their intent ("this project supports Claude Code and Cursor") and have the tool reconcile filesystem state to match. Per-skill overrides handle the long tail of agent-specific skills.

## Command surface

Inspired by Terraform/OpenTofu but trimmed:

| Command | Purpose |
|---------|---------|
| `init` | Scaffold a new `agentskills.yml` |
| `plan` | Dry-run: show what `apply` would change |
| `apply` | Reconcile installed state with spec |
| `add <skill>` | Add a skill to the spec and install it |
| `remove <skill>` | Remove a skill from the spec and uninstall it |
| `upgrade [skill]` | Refresh lockfile to latest matching versions |
| `validate` | Check that the spec is well-formed |
| `diff` | Show drift between installed skills and the lockfile |
| `dev <skill>` | Open a skill in writable scratch mode |
| `freeze <skill>` | Convert scratch changes into a patch file |
| `fork <skill>` | Promote a skill to a local package |

Notably absent: `destroy` (too dramatic for skills — `remove` and `apply --prune` cover the cases).

## Config file resolution

The tool supports two filenames with equal precedence:

- `agentskills.yml` (default, ecosystem-aligned)
- `skillkit.yml` (alternative, future-aligned if rebranding)

If both exist, the tool errors out and asks the user to pick one — silent precedence is a bug magnet.

YAML is the default format. JSON and TOML may be supported later based on demand.

## Out of scope (for v1)

- **Skill authoring/publishing** — this tool consumes skills, it doesn't publish them.
- **Registry hosting** — sources are URLs (git, http, local). No central registry of our own.
- **Runtime orchestration** — this tool installs skills, it doesn't execute them. That's the agent's job.
- **Cross-language tooling** — single CLI, single config format, no embedded SDKs.

## Inspirations

- **Terraform / OpenTofu** — `plan` / `apply` workflow, lockfile discipline, declarative reconciliation
- **Nix** — overlay/override pattern for modifying upstream packages without forking
- **Kustomize (Kubernetes)** — base + overlay model
- **patch-package (npm)** — generated patches as committed artifacts
- **SDKMAN** — friendly CLI ergonomics for managing versioned dev assets
- **Docker (loosely)** — separation of declarative spec from materialized state

## Status

This is a v1 spec, subject to revision before public release. Breaking changes will be tracked in `CHANGELOG.md` and gated behind major version bumps.