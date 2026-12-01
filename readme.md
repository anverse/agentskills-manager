# agentskills-manager

> [!WARNING]
> **Status: concept & development phase.** This project is not ready for production use yet.
> The documentation below describes the target design; most commands are not implemented yet,
> and the CLI surface, config format, and lockfile format may still change without notice.
> See [`spec/milestones/v0.1.md`](spec/milestones/v0.1.md) for the roadmap to the first production-ready release (v0.1.0).

`agentskills-manager` (CLI: `asm`) is a package manager for [agentskills](https://agentskills.io).
Like `npm`, `uv` or `cargo` for code dependencies, you declare the skills for your project in a single config.
`agentskills-manager` pins them with a lockfile, and installs them reproducibly across machines and contributors.
Everything is based on git. No central registry, no proprietary hosting, no vendor lock-in.

## Why a package manager?

The dominant workflow today is manual copy-paste: find a useful skill, drop it into `.agents/skills/`, commit, done.
That works for one project once, but it breaks down as soon as you try to share skills across projects or keep them current:

- **No declared dependencies.** Skills accumulate through ad-hoc copies with nothing declaring which skill came from where. Useful skills often migrate to personal scope (`~/.agents/skills/`) to work everywhere. It gets invisible to the team and undeclared in the project. A new contributor doesn't know what to copy or from where.
- **Copies drift silently.** The same skill ends up copied independently into every project that needs it. Each copy evolves separately: an edit here, a tweak there, an outdated version elsewhere. There's no single source of truth, just a growing delta between files that started identical.
- **Edits break the upstream link.** Copy a skill, tweak it to fit your project, and you lose the connection to its source. When the original gets a bug fix, there's no way to pull in just that change. Your edits are tangled with the original and untangling them is a manual diff exercise.
- **Updates are absent or opaque.** Most copied skills sit unchanged forever. There's nothing to trigger an update. Just using CLIs without config file, updates are applied automatically, but silently: changes land without a diff and without a review step.

`agentskills-manager` fixes all of them.
One manifest declares your skills.
One lockfile pins exact versions.
One command (`asm install`) makes reality match the manifest.

## Installation

### Homebrew

```sh
brew install anverse/tap/agentskills-manager
```

### Nix

Flake-based:

```sh
nix profile install github:anverse/agentskills-manager
```

Or one-shot:

```sh
nix run github:anverse/agentskills-manager
```

### Scoop (Windows)

```powershell
scoop bucket add anverse https://github.com/anverse/scoop-bucket
scoop install anverse/agentskills-manager
```

## Quick start

Initialize a new project:

```bash
asm init
```

This creates an `agentskills.yml` file in the current directory:

```yaml
version: 1

skills:
  - skill: brainstorming
    source: https://github.com/obra/superpowers
    version: v6.1.1

  - skill: skill-creator
    source: https://github.com/anthropics/skills
```

Preview what will happen (without changing anything):

```bash
asm install --dry-run
```

```
.agents/skills/          (default)
  + brainstorming        v6.1.1           install   (github.com/obra/superpowers)
  + skill-creator        main @ fa0fa64   install   (github.com/anthropics/skills)

Summary: 2 to install, 0 to update, 0 to remove.
```

Install the skills:

```bash
asm install
```

`asm install` writes `agentskills.lock` pinning exact versions and content hashes. Commit both files to git.

By default, skills install to `.agents/skills/`, the cross-agent location read by agentskills-compatible tools.
To target a specific agent like Claude Code (which reads `.claude/skills/`), see the next section.

## Targeting agents

`asm` lets you control which agents you're targeting and where skills land.

Different agents read skills from different directories.
Claude Code reads `.claude/skills/`, Cursor reads `.cursor/skills/`, and most agentskills-compatible tools read `.agents/skills/` as the cross-agent default.

### Default behavior

If you don't configure anything, `asm` installs to `.agents/skills/` which is the broadest-compatibility location.
Most modern agents read this directory.

### Declaring target agents globally

Add an `agents` block at the root of `agentskills.yml` to declare which agents your project targets.
Skills will be installed to all targeted agents' directories.

```yaml
version: 1

agents:
  - default          # installs to .agents/skills/
  - claude-code      # installs to .claude/skills/
  - cursor           # installs to .cursor/skills/

skills:
  - skill: code-reviewer
    source: https://github.com/anthropics/skills
```

`asm` ships with built-in definitions for common agents (`default`, `claude-code`, `cursor`, and others as the ecosystem grows). Run `asm agents list` to see the built-in list.

### Custom agent definitions

If you use an agent `asm` doesn't know about, define it inline:

```yaml
agents:
  - name: my-custom-agent
    path: .myagent/skills
```

### Per-skill agent targeting

Sometimes a skill only makes sense for a specific agent (e.g. a Cursor-specific workflow that doesn't apply to Claude Code). Override the targeting per skill:

```yaml
agents:
  - claude-code
  - cursor

skills:
  - skill: code-reviewer
    source: https://github.com/anthropics/skills
    # uses both targeted agents (default behavior)

  - skill: cursor-helper
    source: https://github.com/community/skills
    agents: [cursor]              # only installs for Cursor

  - skill: claude-debug
    source: https://github.com/community/skills
    agents: [claude-code]         # only installs for Claude Code
```

### Why declare agents at all?

If you're fine with the default `.agents/skills/` location and your agent reads it, you don't need to declare anything. Declaring agents matters when:

- **You target specifically one agent**. Or a new agent doesn't comply with the standard that falls-back to `.agents/skills/`.
- **You support multiple agents on the same project**. Declaring them means new contributors get the right skills installed for whichever agent they use.
- **You have agent-specific skills**.

## Command-line reference

| Command | What it does |
|---------|--------------|
| `asm init` | Create a new `agentskills.yml` |
| `asm install` | Install/update skills to match the manifest and lockfile |
| `asm install --dry-run` | Show what `install` would change without touching the filesystem |
| `asm add <skill>` | Add a skill to the manifest and install it |
| `asm remove <skill>` | Remove a skill from the manifest and uninstall it |
| `asm upgrade [skill]` | Refresh lockfile to latest matching versions |
| `asm validate` | Check that the manifest is well-formed |
| `asm diff` | Show drift between installed skills and the lockfile |
| `asm agents list` | List the agents `asm` knows about out of the box (e.g. `claude-code`, `cursor`, `default`) along with the skill directories they install to — useful when declaring `agents:` in `agentskills.yml` |

## Configuration reference

See [`spec/schema/v1.schema.json`](spec/schema/v1.schema.json) for the full `agentskills.yml` schema (JSON Schema 2020-12). Key points:

- `source` supports `https://` and `ssh://` URLs as well as scp-style `git@host:path` (git); use a local `path:` (without `source`) for development. The scheme is required — bare `github.com/owner/repo` is not accepted
- `version` pins an exact tag (e.g. `v1.1.0`); use `sha:` to pin an exact commit, or `branch:` to track a branch — the three are mutually exclusive (semver constraints like `^2.0.0` are planned, not yet supported)
- `agents` at the root sets the default install targets; per-skill `agents:` overrides it entirely
- `lockfile:` optionally sets a custom lockfile path (defaults to `agentskills.lock` next to the config)

## Alternatives

- [skills.sh](https://www.skills.sh/) ([GitHub](https://github.com/vercel-labs/skills))
- [skillshare](https://skillshare.runkids.cc/) ([GitHub](https://github.com/runkids/skillshare))

## License

Apache 2.0
