# Development

How to build, run, and test `asm` locally.

## Prerequisites

Choose one of:

- **Nix flake (recommended).** Provides Go, Task, and GoReleaser at pinned versions:

  ```sh
  nix develop
  ```

  Or with [direnv](https://direnv.net/): `echo "use flake" > .envrc && direnv allow`.

- **Manual.** Install Go (see `flake.nix` for the current version), plus
  [go-task](https://taskfile.dev) and optionally
  [goreleaser](https://goreleaser.com) if you want to exercise the release pipeline.

## Common tasks

```sh
task verify         # lint + build + test + e2e (run before committing)
task build          # build into bin/asm
task test           # unit tests
task test:cover     # unit tests with coverage report
task e2e            # end-to-end testscript suite (depends on build)
task lint           # go vet + gofmt check
task fmt            # format all Go source files
task tidy           # go mod tidy
task clean          # remove build artifacts (bin/)
task nix:build      # build via the nix flake
task nix:run        # nix-built binary, prints --version
task goreleaser:snapshot  # dry-run the goreleaser pipeline locally (no publish)
```

For a real release, see [Releasing](#releasing) below.

To verify the latest published release installs correctly:

```sh
task smoke          # brew + nix (isolated containers) + scoop (GitHub-hosted Windows runner)
```

`task smoke:scoop` needs an authenticated `gh` CLI: since there is no local
Windows machine, it triggers `.github/workflows/smoke-windows.yml`, which
installs the released Scoop manifest on a `windows-latest` runner.

Run the binary directly:

```sh
./bin/asm --version
./bin/asm version
```

## Running latest code without installation

### Option 1: `nix run` (recommended)

```sh
nix run . -- --version
```

The `.` tells Nix to build from your current code. The binary goes into `/nix/store`; nothing pollutes your workspace. Rebuilds automatically when you change Go sources.

### Option 2: Build once, reuse the binary

```sh
# Build via Nix (creates ./result symlink)
nix build
./result/bin/asm --version
```

### Option 3: Traditional Go build

```sh
go build -o /tmp/asm ./cmd/asm
/tmp/asm --version
```

Pick `nix run .` if you're iterating on code and want the latest build every time with zero manual steps.

## Windows

Windows is a first-class platform (see
[ADR-016](./spec/decisions/ADR-016-windows-support.md)): GoReleaser
cross-compiles `windows/amd64` and `windows/arm64` zips, and the release
publishes a Scoop manifest next to the Homebrew formula. Development happens
on macOS/Linux; correctness on Windows is enforced by CI, which runs the full
suite (`task lint`, `task test`, `task e2e`) on a `windows-latest` runner.

Practical consequences for code:

- Use `filepath` (never hardcoded `/`), `os.UserHomeDir()`, `os.UserConfigDir()`.
- Symlinks need Developer Mode/admin on Windows — the install mechanism
  symlinks on Unix and copies on Windows (ADR-016).

## Two build paths (intentional)

The repo carries **two** sets of build instructions:

1. **`.goreleaser.yaml`** — produces release archives (linux/darwin/windows ×
   amd64/arm64), checksums, and pushes the Homebrew formula to
   [anverse/homebrew-tap](https://github.com/anverse/homebrew-tap) and the
   Scoop manifest to
   [anverse/scoop-bucket](https://github.com/anverse/scoop-bucket). Used by
   the `release` GitHub workflow on tag push.
2. **`flake.nix`** — produces a reproducible Nix package and provides the dev
   shell. Used by `nix profile install`, `nix run`, and the `nix-build` CI job.

The build flags (`-trimpath`, `-ldflags`) are duplicated between the two. This
is deliberate: each tool needs its own native description and there is no
clean shared format. When changing ldflags or build settings, update **both**.

## Releasing

Cutting a release is one command:

```sh
task release VERSION=v0.1.0
```

That target runs [`scripts/release.sh`](./scripts/release.sh), which:

1. Bumps the `version` attribute in [`flake.nix`](./flake.nix) to the
   bare semver (`0.1.0`).
2. Re-pins `vendorHash` by running `nix build` against `lib.fakeHash`
   and parsing the recovered hash from the failure message. When
   `go.mod` hasn't changed, the hash comes back identical and the net
   diff is just the version bump.
3. Verifies the bumped flake builds (`nix build .#default`).
4. Commits the change as `release v0.1.0`.
5. Creates an annotated tag and pushes the commit + tag atomically.

The tag-push triggers [`.github/workflows/release.yml`](./.github/workflows/release.yml),
which runs GoReleaser to build archives, publish the GitHub release, and push
a regenerated Homebrew formula (`Formula/agentskills-manager.rb`) to
[anverse/homebrew-tap](https://github.com/anverse/homebrew-tap) and Scoop
manifest (`bucket/agentskills-manager.json`) to
[anverse/scoop-bucket](https://github.com/anverse/scoop-bucket). The pushes
use installation tokens minted from the respective release-bot GitHub Apps
(`HOMEBREW_BOT_APP_ID` / `HOMEBREW_BOT_PRIVATE_KEY` and `SCOOP_BOT_APP_ID` /
`SCOOP_BOT_PRIVATE_KEY` org secrets, managed in the infrastructure repo).

The script refuses to run on a dirty working tree, on an existing tag,
or with a malformed version. If anything fails before the `git push`,
recovery is `git reset --hard origin/<branch>` — nothing is published
until the tag reaches `origin`.

Tags use the `v` prefix because Go modules require it (`go install
…@v0.1.0` only resolves when the underlying tag is `v0.1.0`).
GoReleaser, Homebrew, Scoop, and GitHub release UIs follow the same
convention. Strip the prefix in scripts with `${TAG#v}` when you need
a bare semver.

Why one command instead of `git tag && git push`: the flake's embedded
`version` string would otherwise lag the tag by one commit, making
`nix run github:anverse/agentskills-manager/vX.Y.Z -- --version` report
the previous version.

## Repository layout

```
cmd/asm/              # main entry point
internal/             # implementation packages
test/e2e/             # testscript-based end-to-end tests (task e2e)
scripts/smoke-test/   # release installer smoke tests (task smoke)
examples/             # example configurations
spec/                 # authoritative specification + ADRs
docs/                 # supplementary documentation
```

See [`spec/readme.md`](./spec/readme.md) for the design specification.
