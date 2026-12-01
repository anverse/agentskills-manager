# agentskills-manager

> [!WARNING]
> **Status: concept & development phase.** This project is not ready for production use yet.
> The documentation below describes the target design; most commands are not implemented yet,
> and the CLI surface, config format, and lockfile format may still change without notice.
> See [`spec/milestones/v0.1.md`](spec/milestones/v0.1.md) for the roadmap to the first production-ready release (v0.1.0).

`agentskills-manager` (CLI: `asm`) is a package manager for [agentskills](https://agentskills.io).
Declare the skills your project uses in one file, point each one at a git repository and pin a version.
`asm` installs exactly those files, verified by hash, on your laptop, on every teammate's machine, in CI and in cloud agent sandboxes.

A git URL is all you need. Any forge, public or private. No registry, no account, no install scripts.
Inspired by Go modules.

## What asm is for

`asm` does one thing: manage agent skills for a project, declaratively.
It is built for two moments:

- **Daily development.** Add, upgrade and remove skills like any other dependency. Teammates get the same set with `asm install`.
- **Provisioning.** A fresh dev box, CI runner, container or cloud agent sandbox gets its skills in one unattended step: `git clone … && asm install`.

`asm` does not:

- host, publish, rank or search skills. Find them anywhere and paste the git URL.
- manage MCP servers, agent settings, rules or anything else that is not a skill.
- run code from skills. Installing only writes files. Nothing is executed.
- judge whether a skill is safe. You get exactly what you pinned. Review it like any other dependency.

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

`asm install` also writes `agentskills.lock`.
It records the exact commit and a content hash of every skill, so every later `asm install` produces the same files.
Commit both files to git.

By default, skills install to `.agents/skills/`, the cross-agent location read by agentskills-compatible tools.
To install for a specific agent like Claude Code (which reads `.claude/skills/`), see [Install targets](#install-targets).

## Core ideas

- **Any git URL works.** `source:` takes the URL you would pass to `git clone`: GitHub, GitLab, Codeberg or your own server, over HTTPS or SSH. `asm` uses your git, so private repositories work wherever `git clone` does.
- **Skills can live anywhere in the repository.** `skill:` names the skill, and `asm` finds the one `SKILL.md` with that name, at the root, in `skills/` or deeper. If the name occurs twice, point at one with `path:`.
- **You choose the version.** Pin a tag with `version:` or a commit with `sha:`, or follow a `branch:`. Pin a tag or commit for skills you rely on.
- **Nothing changes by surprise.** Skills only change when you edit `agentskills.yml` or run `asm upgrade`. Both show up as a diff of the lockfile, ready for review.

## Install targets

A target is a directory `asm` installs skills into.
You choose the targets, so skills land where your agents look for them.

Different agents read skills from different directories.
Claude Code reads `.claude/skills/`, Cursor reads `.cursor/skills/`, and most agentskills-compatible tools read `.agents/skills/` as the cross-agent default.

### Default behavior

If you don't configure anything, `asm` installs to `.agents/skills/` which is the broadest-compatibility location.
Most modern agents read this directory.

### Declaring targets globally

Add a `targets` list at the root of `agentskills.yml`.
Every skill is installed into all of these directories.

```yaml
version: 1

targets:
  - default          # installs to .agents/skills/
  - claude-code      # installs to .claude/skills/
  - cursor           # installs to .cursor/skills/

skills:
  - skill: code-reviewer
    source: https://github.com/anthropics/skills
```

`asm` ships with built-in targets for common agents (`default`, `claude-code`, `cursor`, and others as the ecosystem grows). Each is named after the agent that reads its directory. Run `asm targets list` to see the built-in list.

### Custom targets

If you use an agent `asm` doesn't know about, define its directory inline:

```yaml
targets:
  - name: my-custom-agent
    path: .myagent/skills
```

### Per-skill targets

Sometimes a skill only makes sense for a specific agent (e.g. a Cursor-specific workflow that doesn't apply to Claude Code). Override the targets per skill:

```yaml
targets:
  - claude-code
  - cursor

skills:
  - skill: code-reviewer
    source: https://github.com/anthropics/skills
    # uses both global targets (default behavior)

  - skill: cursor-helper
    source: https://github.com/community/skills
    targets: [cursor]             # only installs for Cursor

  - skill: claude-debug
    source: https://github.com/community/skills
    targets: [claude-code]        # only installs for Claude Code
```

### Copy instead of symlink

By default, `asm` symlinks each skill from a shared store into the target directory. Where symlinks are not possible (e.g. Windows without Developer Mode), it copies.
Some setups need real files: an agent that doesn't follow symlinks, or a container that mounts only the project directory.
Request copies for all targets or for one:

```yaml
link: copy                # all targets

targets:
  - default
  - name: claude-code
    link: copy            # only this target
```

`asm install --copy` and the `ASM_LINK=copy` environment variable do the same for a single run or machine.

### Why declare targets at all?

If you're fine with the default `.agents/skills/` location and your agent reads it, you don't need to declare anything. Declaring targets matters when:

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
| `asm targets list` | List the built-in targets (e.g. `claude-code`, `cursor`, `default`) along with the directories they install to — useful when declaring `targets:` in `agentskills.yml` |

## Configuration reference

See [`spec/schema/v1.schema.json`](spec/schema/v1.schema.json) for the full `agentskills.yml` schema (JSON Schema 2020-12). Key points:

- `source` supports `https://` and `ssh://` URLs as well as scp-style `git@host:path` (git); use a local `path:` (without `source`) for development. The scheme is required — bare `github.com/owner/repo` is not accepted
- `version` pins an exact tag (e.g. `v1.1.0`); use `sha:` to pin an exact commit, or `branch:` to track a branch — the three are mutually exclusive (semver constraints like `^2.0.0` are planned, not yet supported)
- `targets` at the root sets the default install targets; per-skill `targets:` overrides it entirely
- `skill` finds the one `SKILL.md` in the repository with that name; `path` points at a skill directory explicitly; set both to verify the name at that path
- `link: copy` (top level or on a target) installs real copies instead of symlinks
- `lockfile:` optionally sets a custom lockfile path (defaults to `agentskills.lock` next to the config)

## Alternatives

Other tools take different approaches. Pick what fits your workflow.

- [skills.sh](https://www.skills.sh/) ([GitHub](https://github.com/vercel-labs/skills)): directory of agent skills with install leaderboards, plus the `npx skills` CLI.
- [skillshare](https://skillshare.runkids.cc/) ([GitHub](https://github.com/runkids/skillshare)): syncs skills, agents, MCP servers, hooks and rules to AI coding tools from one source.

## License

Apache 2.0
