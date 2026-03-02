#!/usr/bin/env pwsh
$ErrorActionPreference = "Stop"

function Write-ErrorMessage {
    Write-Error "A2UI bundling failed. Re-run with: pnpm canvas:a2ui:bundle"
    Write-Error "If this persists, verify pnpm deps and try again."
}

try {
    $ROOT_DIR = Split-Path -Parent $PSScriptRoot
    $HASH_FILE = Join-Path $ROOT_DIR "src\canvas-host\a2ui\.bundle.hash"
    $OUTPUT_FILE = Join-Path $ROOT_DIR "src\canvas-host\a2ui\a2ui.bundle.js"
    $A2UI_RENDERER_DIR = Join-Path $ROOT_DIR "vendor\a2ui\renderers\lit"
    $A2UI_APP_DIR = Join-Path $ROOT_DIR "apps\shared\OpenClawKit\Tools\CanvasA2UI"

    # Docker builds exclude vendor/apps via .dockerignore.
    # In that environment we can keep a prebuilt bundle only if it exists.
    if (-not (Test-Path $A2UI_RENDERER_DIR -PathType Container) -or -not (Test-Path $A2UI_APP_DIR -PathType Container)) {
        if (Test-Path $OUTPUT_FILE -PathType Leaf) {
            Write-Host "A2UI sources missing; keeping prebuilt bundle."
            exit 0
        }
        Write-Error "A2UI sources missing and no prebuilt bundle found at: $OUTPUT_FILE"
        exit 1
    }

    $INPUT_PATHS = @(
        (Join-Path $ROOT_DIR "package.json"),
        (Join-Path $ROOT_DIR "pnpm-lock.yaml"),
        $A2UI_RENDERER_DIR,
        $A2UI_APP_DIR
    )

    # Compute hash using Node.js inline script
    $nodeScript = @'
import { createHash } from "node:crypto";
import { promises as fs } from "node:fs";
import path from "node:path";

const rootDir = process.env.ROOT_DIR ?? process.cwd();
const inputs = process.argv.slice(2);
const files = [];

async function walk(entryPath) {
  const st = await fs.stat(entryPath);
  if (st.isDirectory()) {
    const entries = await fs.readdir(entryPath);
    for (const entry of entries) {
      await walk(path.join(entryPath, entry));
    }
    return;
  }
  files.push(entryPath);
}

for (const input of inputs) {
  await walk(input);
}

function normalize(p) {
  return p.split(path.sep).join("/");
}

files.sort((a, b) => normalize(a).localeCompare(normalize(b)));

const hash = createHash("sha256");
for (const filePath of files) {
  const rel = normalize(path.relative(rootDir, filePath));
  hash.update(rel);
  hash.update("\0");
  hash.update(await fs.readFile(filePath));
  hash.update("\0");
}

process.stdout.write(hash.digest("hex"));
'@

    $env:ROOT_DIR = $ROOT_DIR
    $current_hash = $nodeScript | & node --input-type=module - @INPUT_PATHS
    if ($LASTEXITCODE -ne 0) { throw "Node hash computation failed" }

    if (Test-Path $HASH_FILE) {
        $previous_hash = Get-Content $HASH_FILE -Raw
        $previous_hash = $previous_hash.Trim()
        if ($previous_hash -eq $current_hash -and (Test-Path $OUTPUT_FILE)) {
            Write-Host "A2UI bundle up to date; skipping."
            exit 0
        }
    }

    pnpm -s exec tsc -p (Join-Path $A2UI_RENDERER_DIR "tsconfig.json")
    if ($LASTEXITCODE -ne 0) { throw "TypeScript compilation failed" }

    $rolldownConfig = Join-Path $A2UI_APP_DIR "rolldown.config.mjs"
    if (Get-Command rolldown -ErrorAction SilentlyContinue) {
        & rolldown -c $rolldownConfig
    } else {
        & pnpm -s dlx rolldown -c $rolldownConfig
    }
    if ($LASTEXITCODE -ne 0) { throw "Rolldown bundling failed" }

    Set-Content -Path $HASH_FILE -Value $current_hash -NoNewline
    Write-Host "A2UI bundle created successfully."
}
catch {
    Write-ErrorMessage
    exit 1
}
