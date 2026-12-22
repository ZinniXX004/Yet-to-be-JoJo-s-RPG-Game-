<#
.SYNOPSIS
    Copies /data into the Godot project (Windows equivalent of tools/sync_data.sh).

.DESCRIPTION
    Godot cannot read files outside res://. /data stays the only source: src/game/data/ is
    generated and gitignored. Works in Windows PowerShell 5.1.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tools\sync_data.ps1

    The override applies to this one process and changes no machine-wide setting.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'data'
$destination = Join-Path $root 'src/game/data'

if (-not (Test-Path $source)) {
    throw "Content directory not found: $source"
}

New-Item -ItemType Directory -Force -Path $destination | Out-Null
Get-ChildItem -Path $destination -Filter '*.json' -ErrorAction SilentlyContinue | Remove-Item -Force

$files = Get-ChildItem -Path $source -Filter '*.json'
foreach ($file in $files) {
    Copy-Item -Path $file.FullName -Destination $destination -Force
}

Write-Host ("Synced {0} content file(s) to {1}" -f $files.Count, $destination)
