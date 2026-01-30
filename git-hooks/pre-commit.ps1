#!/usr/bin/env pwsh
# Pre-commit hook for Windows - runs format-staged.js

$ErrorActionPreference = 'Stop'

$root = git rev-parse --show-toplevel 2>$null
if (-not $root) {
    exit 0
}

$scriptPath = Join-Path $root 'scripts/format-staged.js'
if (-not (Test-Path $scriptPath)) {
    Write-Host "[pre-commit] format-staged.js not found, skipping"
    exit 0
}

node $scriptPath
exit $LASTEXITCODE
