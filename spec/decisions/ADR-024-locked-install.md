# ADR-024: Locked Install

**Status:** Proposed
**Date:** 2026-12-01

## Context

`asm install` makes the installed skills match the manifest and the lockfile
(ADR-013). The spec does not define what happens when the two disagree:

- the manifest has an entry the lockfile lacks (a skill was added by hand),
- an entry's selector changed (`version: v1.0.0` became `v1.1.0`),
- the lockfile has an entry the manifest no longer declares,
- the lockfile is missing entirely.

asm serves two situations with opposite needs (goal G6 in
[`spec/goals.md`](../goals.md)):

- **Daily development.** A developer edits `agentskills.yml` and runs
  `asm install`. They expect asm to resolve the new or changed entries and
  update the lockfile, the same way `npm install` or `cargo build` do.
- **Provisioning.** A CI runner, container build or cloud agent sandbox runs
  `asm install` on a fresh checkout without a human watching. It must install
  exactly what the committed lockfile records, or fail. Resolving anew there
  would install commits nobody reviewed (G4), break byte-identical results
  across machines (G3), and silently rewrite a committed file. A loud failure
  beats a quiet mismatch.

Most package managers solve this with a "locked" or "frozen" mode that only
replays the lockfile and errors on any disagreement.

## Prior art

| Tool | Locked behavior |
|------|-----------------|
| npm | `npm ci`: installs from `package-lock.json` only; errors if it does not match `package.json`; never writes the lockfile |
| pnpm | `pnpm install --frozen-lockfile`: same; enabled by default when CI is detected |
| Yarn (Berry) | `yarn install --immutable`: errors if the lockfile would change; default in CI |
| Cargo | `--locked`: error if `Cargo.lock` would change. `--frozen`: `--locked` plus no network |
| Go | `-mod=readonly`: never updates `go.mod`, errors when it would need to (default for most commands since Go 1.16) |
| uv | `uv sync --locked`: errors if `uv.lock` is out of date. `--frozen`: uses the lockfile without checking it |
| Bundler | `bundle install --frozen` / deployment mode: errors if `Gemfile.lock` would change |

## Open questions

Not answered yet. To be decided when this ADR moves to Accepted:

- **Shape.** A flag on `install` (`--locked`, `--frozen`) or a separate
  command (like `npm ci`)?
- **Default.** Opt-in only, or on by default when CI is detected (pnpm,
  Yarn)? Auto-detection is a form of magic (ADR-014).
- **Interactive default.** Should plain `asm install` resolve and write the
  lockfile, or should writing it be reserved for `add`, `remove` and
  `upgrade` (closer to Go's read-only default)?
- **Missing lockfile.** Error in locked mode, certainly. In normal mode,
  create it?
- **Failure reporting.** Exit code (see `concepts/cli-output.md`) and how the
  disagreement is shown to the user.
- **Network.** Is a separate offline variant (Cargo `--frozen`) needed, or is
  a populated store enough?

## Decision

Pending.

## Consequences

Pending.
