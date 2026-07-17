# ADR-010: Implementation Language

**Status:** Accepted
**Date:** 2026-07-17

## Context

`asm` must ship as a cross-platform single binary (macOS, Linux, Windows) performing git operations, filesystem manipulation, YAML/JSON parsing, and lockfile diffing.

Python and Node.js were ruled out early: they require a runtime to be installed, complicate single-binary distribution, and add dependency weight that doesn't fit a utility-grade infrastructure tool.

The two candidates were **Go** and **Rust**.

## Decision

**Go.**

## Rationale

### The work this tool actually does

The core operations are: git clone/fetch, file copy/symlink, YAML parse, JSON write, lockfile diff. This is almost entirely I/O-bound. Rust's primary strengths — memory safety without GC, deterministic performance, fearless concurrency — are largely irrelevant at this tool's scale and workload. There is no meaningful technical reason to choose Rust over Go here.

### Ecosystem fit

Infrastructure and package manager CLIs are dominated by Go: Taskfile, Terraform, kubectl, Hugo, and most of the modern DevOps tooling ecosystem. This is not a coincidence — Go is boring in exactly the right way for this category: fast compile times, trivial cross-compilation, solid standard library, low barrier for contributors.

### Cross-platform, especially Windows

`go-git` is a pure-Go git implementation with no C dependencies. Cross-compilation to Windows (`GOOS=windows GOARCH=amd64`) is a single env-var change and produces a fully static binary. Rust's primary git library (`git2-rs`) wraps `libgit2`, a C library that complicates Windows cross-compilation. The pure-Rust alternative (`gitoxide`) is still maturing.

### Existing experience

The primary author has significant Go experience and limited Rust experience. For a project that needs to ship, the language you know is the right language. Fighting the borrow checker while simultaneously designing the tool is a trap.

### On the "Rust catches more hearts" argument

The appeal of Rust to the frontend community is real — the JS → Rust pipeline is genuine, and frontend developers who use Claude Code or Cursor are exactly this tool's audience. However, this argument requires a long chain of assumptions: that potential contributors will find the project, evaluate it, care what language it's in, and then contribute. A great tool shipped in Go will attract more interest than an unfinished tool in Rust. Ship first.

Rust would be the right choice if this tool were performance-critical (a compiler, a bundler), or if there were already a Rust-experienced team. Neither applies.

## Key Go libraries

| Concern | Library |
|---------|---------|
| Git operations | [`go-git`](https://github.com/go-git/go-git) — pure Go, no C deps |
| YAML parsing | [`github.com/goccy/go-yaml`](https://github.com/goccy/go-yaml) — actively maintained |
| JSON | standard library `encoding/json` |
| CLI framework | `cobra` or `urfave/cli` |

## Consequences

- Windows cross-compilation is straightforward with `go-git`
- Contributors familiar with any Go tooling project will feel at home
- If the project grows and performance becomes a concern, hot paths can always be optimized within Go before considering a language change
