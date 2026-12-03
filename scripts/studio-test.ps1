# Builds the current code into a place file and opens it in a new Roblox Studio window,
# so the game can be play-tested without connecting the Rojo plugin.
# Usage: powershell -NoProfile -ExecutionPolicy Bypass -File scripts/studio-test.ps1 [-NoOpen]
param([switch]$NoOpen)
$ErrorActionPreference = 'Stop'
Set-Location (Split-Path $PSScriptRoot -Parent)

New-Item -ItemType Directory -Force build | Out-Null
$place = (Resolve-Path build).Path + '\EssenceIncremental.rbxlx'
rojo build default.project.json -o $place
if ($LASTEXITCODE -ne 0) { throw 'rojo build failed' }
if ($NoOpen) { return }

$studio = Get-ChildItem "$env:LOCALAPPDATA\Roblox\Versions" -Directory |
    Where-Object { Test-Path "$($_.FullName)\RobloxStudioBeta.exe" } |
    Sort-Object LastWriteTime | Select-Object -Last 1
if (-not $studio) { throw 'Roblox Studio not found' }
Start-Process "$($studio.FullName)\RobloxStudioBeta.exe" -ArgumentList @('-task', 'EditFile', '-localPlaceFile', "`"$place`"")
Write-Host "Opened $place in Roblox Studio"
