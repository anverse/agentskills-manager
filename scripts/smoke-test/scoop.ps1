# End-to-end install test for the Scoop bucket.
#
# Adds the anverse bucket (anverse/scoop-bucket), installs the latest
# released agentskills-manager, and exercises the CLI.
#
# Expects scoop on PATH. Runs on a GitHub-hosted Windows runner via
# .github/workflows/smoke-windows.yml (trigger with `task smoke:scoop`).

$ErrorActionPreference = "Stop"

Write-Host "==> adding bucket anverse (https://github.com/anverse/scoop-bucket)"
scoop bucket add anverse https://github.com/anverse/scoop-bucket
if ($LASTEXITCODE -ne 0) { throw "scoop bucket add failed" }

Write-Host "==> installing anverse/agentskills-manager"
scoop install anverse/agentskills-manager
if ($LASTEXITCODE -ne 0) { throw "scoop install failed" }

Write-Host "==> asm --version"
$out = asm --version
if ($LASTEXITCODE -ne 0) { throw "asm --version failed" }
Write-Host "got: $out"

# Expect three space-separated tokens: <version> <commit> <date>
if ($out -notmatch '^\S+ \S+ \S+$') {
    throw "--version output did not match expected format: '$out'"
}

Write-Host "==> asm version (subcommand)"
asm version
if ($LASTEXITCODE -ne 0) { throw "asm version failed" }

Write-Host "==> scoop e2e: ok"
