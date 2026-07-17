# ADR-010: Implementation Language

**Status:** Open
**Date:** 2026-07-17

## Context

`asm` must ship as a cross-platform single binary (macOS, Linux, Windows) performing git operations, filesystem manipulation, YAML/JSON parsing, and lockfile diffing.

Python and Node.js were ruled out early: they require a runtime to be installed, complicate single-binary distribution, and add dependency weight that doesn't fit a utility-grade infrastructure tool.

## Options

### Go

**Pros:**
- Simple language; low contributor barrier
- Excellent standard library for filesystem, networking, process management
- First-class cross-compilation to all major targets
- Fast compile times and good toolchain ergonomics
- `go-git` library available
- Dominant language for DevOps/infrastructure CLIs (Terraform, kubectl, Hugo, etc.)

**Cons:**
- GC adds a small runtime overhead (irrelevant at this tool's scale)
- Less expressive type system than Rust

### Rust

**Pros:**
- No GC; deterministic performance
- Strong type system catches entire classes of bugs at compile time
- Memory safety without a runtime
- Mature `git2-rs` (`libgit2`) bindings

**Cons:**
- Steeper learning curve; smaller contributor pool
- Slower compile times
- More ceremony for simple tasks

## Decision

**Not yet decided.**

The tool's operations (git clone, file copy, YAML parse, lockfile write) are not performance-sensitive at any realistic scale. The decision should weight contributor accessibility and ecosystem fit more heavily than runtime performance.

**Leans toward Go** given the infrastructure CLI precedent and lower barrier to outside contributions, but not finalized.

## Next step

Pick a language when implementation begins. The choice does not affect the config schema, ADRs, or any other spec artifact.
