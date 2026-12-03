# Runs every check an agent must pass before finishing a task:
# Roblox type check (luau-lsp, strict), lint (selene) and format (stylua).
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/check.ps1 [-Fix]
param([switch]$Fix)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

$defs = '.luau-types/globalTypes.d.luau'
if (-not (Test-Path $defs)) {
    New-Item -ItemType Directory -Force (Split-Path $defs) | Out-Null
    Invoke-WebRequest 'https://raw.githubusercontent.com/JohnnyMorganz/luau-lsp/main/scripts/globalTypes.d.luau' -OutFile $defs -UseBasicParsing
}

$ErrorActionPreference = 'Continue'  # native tools write progress to stderr
$failed = @()
if ($Fix) { stylua src }

# private sourcemap per run, so several agents can run checks at once without touching project files
$sourcemap = ".luau-types/sourcemap-$PID.json"
rojo sourcemap default.project.json -o $sourcemap | Out-Null
Write-Host '== type check' -ForegroundColor Cyan
luau-lsp analyze "--sourcemap=$sourcemap" "--definitions=$defs" --base-luaurc=.luaurc src
if ($LASTEXITCODE -ne 0) { $failed += 'types' }
Remove-Item $sourcemap -ErrorAction SilentlyContinue

Write-Host '== lint' -ForegroundColor Cyan
selene src
if ($LASTEXITCODE -ne 0) { $failed += 'lint' }

Write-Host '== format' -ForegroundColor Cyan
stylua --check src
if ($LASTEXITCODE -ne 0) { $failed += 'format (run with -Fix)' }

if ($failed.Count) { Write-Host "FAILED: $($failed -join ', ')" -ForegroundColor Red; exit 1 }
Write-Host 'All checks passed' -ForegroundColor Green
