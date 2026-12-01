# Concept: CLI Output Streams and Exit Codes

Conventions for what asm writes where and how it exits. Applies to every
command; e2e tests assert against these.

## Streams

Standard Unix separation — **stdout is the result, stderr is the commentary**:

| Stream | Carries |
|--------|---------|
| stdout | The command's primary output: plans (`install --dry-run`), drift reports (`diff`), listings (`targets list`), generated content. What a user would pipe or redirect. |
| stderr | Progress ("Cloning …", "Fetching …"), warnings, and all error messages. |

Consequences:

- `asm install --dry-run > plan.txt` captures exactly the plan, no progress
  noise.
- Commands whose value is a side effect (`install`, `add`, `remove`,
  `upgrade`, `init`) write their human summary to **stdout** (it is the
  result), progress to stderr.
- Interactive git auth prompts pass through to the terminal untouched
  (ADR-020).

These semantics are identical on Windows: PowerShell and cmd both have
separate stdout/stderr with the same redirection operators. Nothing
platform-specific to design; the rule is simply "never mix the two."

## Exit codes

| Code | Meaning |
|------|---------|
| 0 | Success (for `diff` and `validate`: success *and* nothing wrong) |
| 1 | The operation failed, or the check found findings (see below) |
| 2 | Usage error — unknown flag/command, invalid argument combination |

Check-style commands make the code carry the answer, following
`git diff --exit-code` / `grep`:

- **`asm diff`** — `0` no drift, `1` drift found, `2` on operational error
  (can't read lockfile, etc.). CI can gate on it directly:
  `asm diff || echo "skills out of sync"`.
- **`asm validate`** — `0` valid, `1` invalid manifest, `2` on usage error.

All other commands: `0`/`1`/`2`. No signal-derived or command-specific codes
beyond these three values — `%ERRORLEVEL%` / `$LASTEXITCODE` on Windows and
`$?` on Unix see identical numbers.

(Note: Terraform's `-detailed-exitcode` uses 2 for "changes present"; the git
convention — findings = 1, error = 2 — is chosen instead, since asm's mental
model and audience are git-native. Documented so CI users don't assume the
Terraform meaning.)

## Formatting

- **Color** only when the stream is a terminal **and** `NO_COLOR` is unset.
  Redirected output is plain text.
- **No spinners/rewriting** when stderr is not a terminal — CI logs get plain
  progress lines.
- Errors follow the v0.0.8 standard: what happened, where asm looked, what to
  do — on stderr, exit `1`.
- Machine-readable output (`--json`) is out of scope for v0.1; the stream
  discipline above keeps it easy to add later without breaking pipes.
