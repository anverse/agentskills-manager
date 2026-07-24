# ADR-020: Git Execution Strategy

**Status:** Accepted
**Date:** 2026-07-19

## Context

v0.0.5 needs to clone and fetch git repositories. Two implementation routes
exist in Go:

1. **Shell out to the system `git` binary.**
2. **Pure-Go library** ([go-git](https://github.com/go-git/go-git)) — no
   external dependency, fully self-contained binary.

The deciding requirement comes from ADR-002's consequence — *"SSH users must
configure their own keys; the tool does not manage credentials"* — which only
works if the tool **inherits the user's existing git/ssh setup**. Private
repos must work out of the box for anyone whose `git clone` already works:
`~/.ssh/config` (including `IdentityFile`, `ProxyCommand`, host aliases),
ssh-agent, HTTPS credential helpers (`osxkeychain`, `manager`, `gh auth`),
`insteadOf` rewrites, corporate proxies.

## Decision

**asm shells out to the system `git` binary.** One code path, no library
fallback, in v0.1.

- asm checks for `git` on PATH at first use and fails with a clear
  "install git" error otherwise. Any modern git (≥ 2.x) suffices; asm uses
  only long-stable plumbing.
- Repos are cached as clones under `~/.cache/agentskills/git/` (per the
  milestone), fetched — not re-cloned — on subsequent runs.
- Every invocation that produces content to be hashed runs with
  `-c core.autocrlf=false` (and no smudge filters where avoidable) so
  materialized bytes equal committed bytes on all platforms — required by
  ADR-018.
- Auth is entirely git's: asm passes stderr through so interactive prompts
  (passphrases, credential helpers) work, and sets nothing that would override
  the user's git config.

## Rationale

**Every comparable tool converged here.** npm, pnpm, and Bundler shell out to
git for git dependencies; `vercel-labs/skills` drives the git CLI; the `gh`
CLI shells out. Cargo is the instructive exception: it embedded libgit2 and
then had to add the
[`net.git-fetch-with-cli`](https://doc.rust-lang.org/cargo/reference/config.html#netgit-fetch-with-cli)
escape hatch because embedded-library auth kept failing where the git CLI
worked — the canonical answer to "have you tried the self-contained route" is
Cargo users setting that flag.

**go-git's gaps sit exactly on our requirement.** Credential helpers are
unsupported ([go-git#28](https://github.com/go-git/go-git/issues/28),
[go-git#1420](https://github.com/go-git/go-git/issues/1420)); `~/.ssh/config`
support is partial (no `ProxyCommand`, quirks around URL forms); shallow
fetching is inefficient
([go-git#545](https://github.com/go-git/go-git/issues/545)). Each gap lands on
"private repo works with `git clone` but not with asm" — the worst possible
failure mode for a tool whose pitch is reproducible installs.

**The dependency is free in practice.** asm's audience is developers running
coding agents on git repositories; `git` is definitionally present. A
self-contained binary that cannot reach the user's private skills repo is
self-contained in the wrong dimension.

**Why not a hybrid (go-git with CLI fallback)?** Two auth behaviors, two test
matrices, and bugs that depend on which path ran — the worst option for a v0.1
whose hardening budget (v0.0.8) is finite. Cargo's hybrid exists because the
library came first; starting fresh, there is no reason to inherit that
complexity.

## Deferred

- **Optional go-git mode.** If a genuine no-git environment appears (minimal
  containers running asm at build time), a `--git=internal` opt-in could be
  added later. It must be explicit — never a silent fallback with different
  auth behavior.
- **Version-dependent git features** (partial clone, sparse checkout) as
  optimizations, feature-detected, never required.

## Consequences

- asm's platform requirement is "git on PATH" — documented in the readme.
- All ADR-002 auth consequences hold with zero asm code: ssh config, agents,
  credential helpers, and proxies behave exactly as they do for `git clone`.
- E2E tests can use plain local git fixtures (`git init` in a tempdir) —
  no network, no mocked transport.
- CI images (already checkout out code via git) need nothing extra.
