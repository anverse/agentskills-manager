# ADR-016: Windows Support

**Status:** Accepted
**Date:** 2026-07-17

## Context

`asm` targets all major desktop operating systems. Windows is a first-class platform in the agentskills ecosystem — Claude Code, Cursor, and most supported agents run on Windows. The primary author does not own a Windows device but has existing tooling for macOS/Linux (Homebrew, Nix, GoReleaser).

Two concerns initially pushed toward deferring Windows:
1. No Windows device to test on
2. No existing Windows distribution setup

On reflection, both are largely solved by available tooling:
- **GoReleaser** handles cross-compilation and produces Windows binaries as part of the normal release pipeline with minimal extra config
- **Scoop** (the Homebrew equivalent for Windows) uses a simple JSON manifest in a bucket repo — comparable effort to a Homebrew tap formula
- **GitHub Actions `windows-latest` runners** provide a real Windows environment for CI tests without owning a device

## The half-measure is rejected

An intermediate position was considered: write Windows-safe code and add a compile check to CI, but ship no Windows binary and make no Windows support claim.

This is worse than either clean option. It creates false confidence (the code looks portable) with no feedback loop (no real install, no real users, no real bug reports). The codebase drifts silently because nothing forces it to stay correct on Windows.

## Decision

**Windows is supported from v0.1.0.** It is a first-class platform alongside macOS and Linux.

The agents this tool serves — Claude Code, Cursor, Goose, and most others in `docs/targets.md` — all run on Windows. A package manager for those agents must run on Windows too.

## What this means in practice

- GoReleaser configured for `windows/amd64` and `windows/arm64` from v0.1.0
- Scoop bucket created alongside the Homebrew tap
- GitHub Actions CI matrix includes `windows-latest` with the full test suite
- Symlink/copy handled per platform (see below)
- Code written with Windows-safe path handling throughout (`filepath` not hardcoded `/`, `os.UserHomeDir()`, `os.UserConfigDir()`)

## Symlink vs copy on Windows

Windows symlinks require either admin privileges or Developer Mode — neither is a safe assumption for end users. The install mechanism must handle this:

| Approach | Pros | Cons |
|----------|------|------|
| Copy everywhere | Simple, no privilege requirements anywhere | Updates need a re-copy; no single source of truth |
| Symlink Unix, copy Windows | Best UX per platform | Platform-specific code path |
| Symlink everywhere | Consistent | Requires Developer Mode or admin on Windows |

**Decision: symlink on Unix, copy on Windows.** Go's `os.Symlink` returns an error on Windows without Developer Mode; the fallback to copy is handled transparently. This gives the best experience on each platform without requiring elevated privileges.

This must be implemented before the install mechanism is written.

## Update (ADR-017)

ADR-017 extends this decision and defines the two open pieces it left implicit:

- **What the symlink points at:** a per-user content-addressed store
  (`~/.cache/agentskills/store/sha256-…/<name>/`). Agent directories link at the
  per-skill store path; the skills *root* is always a real directory and is
  never itself symlinked.
- **Copy is now a first-class mode, not only the Windows fallback.** It is
  selectable everywhere via `--copy`/`--link`, `ASM_LINK` and the manifest
  `link: copy` (globally or per target), because copy is
  the always-satisfiable, self-contained representation (needed for CI, Docker,
  and deployments that ship only the project directory). Windows is one case of
  the general "copy when symlink is unavailable or unwanted" rule.

See ADR-017 for the full store layout and the symlink-vs-copy resolution order.
