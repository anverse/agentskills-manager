# Goals and non-goals

This document fixes what `agentskills-manager` (`asm`) is for. Every ADR,
concept and command serves at least one goal below and touches no non-goal.

## Purpose

asm manages [agentskills](https://agentskills.io) declaratively and
reproducibly, fetched from any git repository.

## Goals

**G1. One job.** asm installs, pins, updates and removes agentskills.
Nothing else. A feature that is not about getting the declared skills onto
disk does not belong in asm.

**G2. Git only, any forge.** A skill source is a URL that `git clone`
accepts. asm requires no forge API, no account and no central service. Any
host that serves git works: public forges, self-hosted servers, private
repositories. Authentication is entirely git's.
(ADR-002, ADR-020, ADR-021)

**G3. Reproducible.** The same manifest and lockfile produce byte-identical
skills on every machine and operating system. The lockfile pins every skill
to an exact commit and a content hash. (ADR-016, ADR-017, ADR-018, ADR-019)

**G4. Explicit and reviewable.** Installed skills change only through an edit
of the manifest or an explicit `asm upgrade`. Both result in a change to
committed files, so every update is visible as a diff and can be reviewed
before it lands. Contradictions in the manifest are errors, never silently
resolved. (ADR-013, ADR-014, ADR-021)

**G5. Safe by construction.** asm never executes content from a skill.
Installing a skill writes files and nothing else. Fetched content is verified
against its hash before it is used. asm never deletes an entry it cannot prove
it installed. asm stores and manages no credentials.
(ADR-018, ADR-020, ADR-023)

**G6. Development and provisioning alike.** The same tool and the same files
serve a developer's daily workflow and the unattended setup of a fresh
machine: CI runners, containers, cloud development boxes and agent sandboxes.
asm never prompts on its own, produces deterministic output and reports its
result through exit codes. (`concepts/cli-output.md`, ADR-024)

**G7. Cross-platform.** macOS, Linux and Windows are equal targets. (ADR-016)

**G8. Project scope.** Skills are declared per project, in files committed
with the project. (ADR-012)

## Non-goals

These are out of scope permanently. Changing that requires an ADR that
amends this document.

- **Registry or discovery.** asm does not host, publish, index, search, rank
  or review skills. Users find skills elsewhere and declare their git URL.
- **Anything that is not an agentskill.** asm does not manage MCP servers,
  agent settings, rules, prompts, hooks or plugins.
- **Authoring or modifying skills.** asm installs skills as published.
  Changes belong upstream or in a fork. (ADR-011) The one exception is the
  local alias: it rewrites the frontmatter `name` and nothing else, so agents
  see the name the project chose. (ADR-014)
- **Judging skill content.** asm guarantees that the installed skill is
  exactly what was pinned. It does not decide whether that content is safe or
  good. Reviewing a skill before pinning it is the user's responsibility, as
  with any dependency.
- **Running agents.** asm prepares skill directories. It does not start,
  configure or orchestrate agents.

## Deferred

Possible later, always as additions on top of the git-only model. Each has
its own ADR.

- User-level (global) skill scope. (ADR-012)
- Shorthand syntax and forge shortcodes such as `owner/repo`. (ADR-006)
- Semver constraints, as a `version` selector next to `tag`. (ADR-021)

## Inspiration

The sourcing model follows Go modules.

Borrowed:

- **The repository is the identity.** A skill is named by where it lives,
  not by a registered package name.
- **Fetched straight from version control.** No upload or publish step.
- **A committed checksum record.** The lockfile's content hashes play the
  role of `go.sum`: any change to fetched content is detected.

Deliberately different:

- **No proxy or checksum database.** Go uses a module mirror and a public
  checksum database by default. asm always fetches directly with the user's
  git and trusts only the committed lockfile.
- **Full URLs.** Go module paths have no scheme. asm sources are the URLs
  `git clone` takes, with scheme or in scp style. (ADR-021)

The command surface and the manifest plus lockfile workflow follow npm and
Cargo. (ADR-013)

## Using this document

When evaluating a feature or design change:

1. Name the goal it serves. If none, reject it.
2. Check it against the non-goals. If it touches one, reject it or write an
   ADR that amends this document first.
3. Prefer the smallest change that serves the goal.
