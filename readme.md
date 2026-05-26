# agentskills-manager

> A package manager for AI agent skills. Declare your dependencies, lock versions, install reproducibly.

`agentskills-manager` (CLI: `asm`) is a package manager for [agentskills](https://agentskills.org).
Like `npm`, `uv` or `cargo` for code dependencies, you declare the skills for your project in a single config.
`agentskills-manager` pins them with a lockfile, and installs them reproducibly across machines and contributors.

## Why a package manager?

The dominant workflow today is manual copy-paste: find a useful skill, drop it into `.claude/skills/`, commit, done.
That works for one project once, but it breaks down as soon as you try to share skills across projects or keep them current:

- **No declared dependencies.** Skills accumulate through ad-hoc copies with nothing declaring which skill came from where. Useful skills often migrate to personal scope (`~/.claude/skills/`) to work everywhere. It gets invisible to the team and undeclared in the project. A new contributor doesn't know what to copy or from where.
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

## Quick start

Initialize a new project:

```bash
asm init
```

This creates an `agentskills.yml` file in the current directory:

```yaml
version: 1

skills:
  - name: code-reviewer
    source: github.com/anthropics/skills/code-reviewer
    version: ^2.1.0

  - name: test-writer
    source: github.com/community/skills/test-writer
    version: 1.4.2
```

Preview what will happen (without changing anything):

```bash
asm install --dry-run
```

```
+ install code-reviewer  @ 2.3.1 (from github.com/anthropics/skills/code-reviewer)
+ install test-writer    @ 1.4.2 (from github.com/community/skills/test-writer)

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

Good news: when an agent supports multiple skill directories, **it merges them** rather than picking one.
So you can have skills in both `.agents/skills/` and `.claude/skills/` and Claude Code will see both.
Project-level skills typically override personal ones if names collide.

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
  - name: code-reviewer
    source: github.com/anthropics/skills
    dir: skills/code-reviewer
    version: ^2.1.0
```

`asm` ships with built-in definitions for common agents (`default`, `claude-code`, `cursor`, and others as the ecosystem grows). Run `asm agents list` to see the built-in list.

### Custom agent definitions

If you use an agent `asm` doesn't know about, define it inline:

```yaml
agents:
  - name: my-custom-agent
    skills_dir: .myagent/skills
    # optional: where user/global skills live for this agent
    user_skills_dir: ~/.myagent/skills
```

### Per-skill agent targeting

Sometimes a skill only makes sense for a specific agent (e.g. a Cursor-specific workflow that doesn't apply to Claude Code). Override the targeting per skill:

```yaml
agents:
  - claude-code
  - cursor

skills:
  - name: code-reviewer
    source: github.com/anthropics/skills/code-reviewer
    version: ^2.1.0
    # uses both targeted agents (default behavior)

  - name: cursor-only-helper
    source: github.com/community/skills/cursor-helper
    version: 1.0.0
    agents: [cursor]              # only installs for Cursor

  - name: claude-debug-flow
    source: github.com/community/skills/claude-debug
    version: 2.1.0
    agents: [claude-code]         # only installs for Claude Code
```

### Why declare agents at all?

If you're fine with the default `.agents/skills/` location and your agent reads it, you don't need to declare anything. Declaring agents matters when:

- **You target specifically one agent**. Or a new agent doesn't comply with the standard that falls-back to `.agents/skills/`.
- **You support multiple agents on the same project** — declaring them means new contributors get the right skills installed for whichever agent they use.
- **You have agent-specific skills**.

## Modifying skills locally (coming soon)

Sometimes you want to tweak a skill without forking the whole thing. `agentskills-manager` supports three layers of modification, in increasing order of weight:

### 1. Config-level overrides

Some skills expose tunable parameters in their `SKILL.md` frontmatter. When they do, you can set those parameters in `agentskills.yml` without touching the skill's files:

```yaml
skills:
  - name: code-reviewer
    source: github.com/anthropics/skills/code-reviewer
    version: ^2.1.0
    config:
      strictness: high
      languages: [python, typescript]
```

For this to work, the skill author needs to declare which parameters are configurable in the skill's frontmatter — for example:

```markdown
---
name: code-reviewer
description: Reviews code for bugs and style issues.
config:
  strictness:
    type: string
    enum: [low, medium, high]
    default: medium
  languages:
    type: array
    default: [python]
---

# Code Reviewer

When reviewing, apply {{config.strictness}} strictness to {{config.languages}}.
...
```

The tool substitutes the config values into the skill at install time. If a skill doesn't expose any config, this layer simply isn't available — skip to overlays or patches instead.

### 2. File overlays

Drop modified files in a tracked `overrides/` directory. They shadow the corresponding files in the installed skill on every `install`:

```
my-project/
├── agentskills.yml
├── agentskills.lock
└── overrides/
    └── code-reviewer/
        └── SKILL.md          # your customized version
```

### 3. Patches

For surgical edits to existing skill files, generate a diff:

```bash
asm dev code-reviewer       # opens a writable copy
# ... edit files ...
asm freeze code-reviewer    # turns your changes into a patch file
```

The patch is stored as `patches/code-reviewer.patch` and reapplied on every `install`. If the upstream skill changes incompatibly, the patch fails loudly — exactly what you want.

### 4. Forking

When modifications get substantial, promote the skill to a local package:

```bash
asm fork code-reviewer
```

This copies the skill into `skills/code-reviewer/` and rewrites your `agentskills.yml` to point at the local path. From there, it's yours to evolve.

## Project structure

A typical project looks like this:

```
my-project/
├── agentskills.yml      # manifest (commit this)
├── agentskills.lock     # pinned versions (commit this)
├── overrides/           # file overlays (commit this)
├── patches/             # generated patches (commit this)
├── skills/              # forked/local skills (commit this)
├── .agents/skills/      # installed skills, default location (gitignore)
├── .claude/skills/      # installed skills for Claude Code (gitignore)
└── .cursor/skills/      # installed skills for Cursor (gitignore)
```

Only the install directories for agents you actually target will be created. Always gitignore them — they're regenerated from `agentskills.lock` on every `asm install`.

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

See [docs/config.md](docs/config.md) for the full `agentskills.yml` schema, including version constraints, source types (git, http, local, registry), private registry auth, and per-environment profiles.

## Status

Early alpha. The manifest format may change before 1.0. Pin to specific versions in production.

## Contributing

Issues and PRs welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for the dev setup.

## License

Apache 2.0
