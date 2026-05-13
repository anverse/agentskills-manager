# agentskills-manager

> Declarative skill management for AI coding agents — define once, install reproducibly.

`agentskills-manager` (CLI: `skipper`) is a declarative tool for managing [agentskills](https://agentskills.org) across your projects. Instead of imperatively installing skills one by one ~~with a package manager~~, you declare what your agent needs in a single config file. The tool figures out the rest — fetching, installing, locking versions, and tracking your local modifications.

~~Think of your agent as a ship and skills as its cargo. The skipper reads the manifest, loads the right cargo from the right ports, and keeps a log so the same load can be reproduced anywhere.~~

## Why declarative?

The dominant workflow today is manual copy-paste: find a useful skill, drop it into `.claude/skills/`, commit, done. That works for one project once — but the approach breaks down as soon as you try to share skills across projects or keep them current:

- **No declared dependencies.** Skills accumulate through ad-hoc copies with nothing declaring which skill came from where. Useful skills often migrate to personal scope (`~/.claude/skills/`) to work everywhere — invisible to the team and undeclared in the project. A new contributor doesn't know what to copy or from where.
- **Copies drift silently.** The same skill ends up copied independently into every project that needs it. Each copy evolves separately: an edit here, a tweak there, an outdated version elsewhere. There's no single source of truth — just a growing delta between files that started identical.
- **Edits break the upstream link.** Copy a skill, tweak it to fit your project, and you lose the connection to its source. When the original gets a bug fix, there's no way to pull in just that change — your edits are tangled with the original and untangling them is a manual diff exercise.
- **Updates are absent or opaque.** Most copied skills sit unchanged forever — there's nothing to trigger an update. With the plugin marketplace, updates can be applied automatically, but silently: changes land without a diff and without a review step.

`agentskills-manager` fixes all four. One config file declares your skills. One lockfile pins exact versions. One command (`skipper apply`) makes reality match the spec.

## Installation

```bash
# npm
npm install -g agentskills-manager

# Homebrew (coming soon)
brew install agentskills-manager

# From source
git clone https://github.com/<org>/agentskills-manager
cd agentskills-manager && make install
```

Verify the install:

```bash
skipper --version
```

## Quick start

Initialize a new project:

```bash
skipper init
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

Preview what will happen:

```bash
skipper plan
```

```
+ install code-reviewer @ 2.3.1 (from github.com/anthropics/skills/code-reviewer)
+ install test-writer    @ 1.4.2 (from github.com/community/skills/test-writer)

Plan: 2 to install, 0 to update, 0 to remove.
```

Apply the plan:

```bash
skipper apply
```

By default, skills install to `.agents/skills/` — the cross-agent location read by Cursor and other agentskills-compatible tools. To target a specific agent like Claude Code (which reads `.claude/skills/`), see the next section.

`skipper apply` also writes `agentskills.lock` pinning exact versions and content hashes. Commit both files to git.

## Daily commands

| Command | What it does |
|---------|--------------|
| `skipper init` | Create a new `agentskills.yml` |
| `skipper plan` | Show what `apply` would change |
| `skipper apply` | Install/update skills to match the spec |
| `skipper add <skill>` | Add a skill to the spec and install it |
| `skipper remove <skill>` | Remove a skill from the spec and uninstall it |
| `skipper upgrade [skill]` | Refresh lockfile to latest matching versions |
| `skipper validate` | Check that the spec is well-formed |
| `skipper diff` | Show drift between installed skills and the lockfile |
| `skipper agents list` | Show built-in agent definitions |

## Targeting agents

Different agents read skills from different directories. Claude Code reads `.claude/skills/`, Cursor reads `.cursor/skills/` and `.agents/skills/`, and most agentskills-compatible tools read `.agents/skills/` as the cross-agent default.

Good news: when an agent supports multiple skill directories, **it merges them** rather than picking one. So you can have skills in both `.agents/skills/` and `.claude/skills/` and Claude Code will see both. Project-level skills typically override personal ones if names collide.

`skipper` lets you control which agents you're targeting and where skills land.

### Default behavior

If you don't configure anything, `skipper` installs to `.agents/skills/` — the broadest-compatibility location. Most modern agents read this directory.

### Declaring target agents globally

Add an `agents` block at the root of `agentskills.yml` to declare which agents your project targets. Skills will be installed to all targeted agents' directories.

```yaml
version: 1

agents:
  - claude-code      # installs to .claude/skills/
  - cursor           # installs to .cursor/skills/ and .agents/skills/
  - default          # installs to .agents/skills/

skills:
  - name: code-reviewer
    source: github.com/anthropics/skills/code-reviewer
    version: ^2.1.0
```

`skipper` ships with built-in definitions for common agents (`claude-code`, `cursor`, `default`, and others as the ecosystem grows). Run `skipper agents list` to see the built-in list.

### Custom agent definitions

If you use an agent `skipper` doesn't know about, define it inline:

```yaml
agents:
  - claude-code
  - name: my-custom-agent
    skills_dir: .myagent/skills
    # optional: where personal/global skills live for this agent
    user_skills_dir: ~/.myagent/skills
```

Custom definitions can also live in a separate file (`agents.yml`) and be referenced from the main spec — useful when sharing agent profiles across projects.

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

When `agents` is set on a skill, it must reference agents already declared in the global `agents` block — `skipper` errors out otherwise to catch typos.

### Why declare agents at all?

If you're fine with the default `.agents/skills/` location and your agent reads it, you don't need to declare anything. Declaring agents matters when:

- **You target Claude Code** — it currently only reads `.claude/skills/`, so you need to install there explicitly.
- **You support multiple agents on the same project** — declaring them means new contributors get the right skills installed for whichever agent they use.
- **You have agent-specific skills** — per-skill `agents:` gating only works when those agents are declared globally.

## Modifying skills locally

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

Drop modified files in a tracked `overrides/` directory. They shadow the corresponding files in the installed skill on every `apply`:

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
skipper dev code-reviewer       # opens a writable copy
# ... edit files ...
skipper freeze code-reviewer    # turns your changes into a patch file
```

The patch is stored as `patches/code-reviewer.patch` and reapplied on every `apply`. If the upstream skill changes incompatibly, the patch fails loudly — exactly what you want.

### 4. Forking

When modifications get substantial, promote the skill to a local package:

```bash
skipper fork code-reviewer
```

This copies the skill into `skills/code-reviewer/` and rewrites your `agentskills.yml` to point at the local path. From there, it's yours to evolve.

## Project structure

A typical project looks like this:

```
my-project/
├── agentskills.yml      # declarative spec (commit this)
├── agentskills.lock     # pinned versions (commit this)
├── overrides/           # file overlays (commit this)
├── patches/             # generated patches (commit this)
├── skills/              # forked/local skills (commit this)
├── .agents/skills/      # installed skills, default location (gitignore)
├── .claude/skills/      # installed skills for Claude Code (gitignore)
└── .cursor/skills/      # installed skills for Cursor (gitignore)
```

Only the install directories for agents you actually target will be created. Always gitignore them — they're regenerated from `agentskills.lock` on every `skipper apply`.

## Configuration reference

See [docs/config.md](docs/config.md) for the full `agentskills.yml` schema, including version constraints, source types (git, http, local, registry), private registry auth, and per-environment profiles.

## Status

Early alpha. The config format may change before 1.0. Pin to specific versions in production.

## Contributing

Issues and PRs welcome. See [CONTRIBUTING.md](CONTRIBUTING.md) for the dev setup.

## License

MIT