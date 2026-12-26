[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'render-platform-packages.ps1') -RepositoryRoot $RepositoryRoot
& (Join-Path $PSScriptRoot 'validate-links.ps1') -RepositoryRoot $RepositoryRoot

$jsonFiles = Get-ChildItem -LiteralPath $RepositoryRoot -Recurse -File -Filter '*.json' | Where-Object { $_.FullName -notmatch '\\\.git\\' }
foreach ($file in $jsonFiles) {
    Get-Content -LiteralPath $file.FullName -Raw | ConvertFrom-Json | Out-Null
}

$catalog = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'source\routing\error-catalog.json') -Raw | ConvertFrom-Json
foreach ($entry in $catalog.errors) {
    if ($entry.code -notmatch '^0x[0-9A-Fa-f]{8}$') { throw "Invalid error code: $($entry.code)" }
    if ($entry.symbol -notmatch '^[A-Z][A-Z0-9_]+$') { throw "Invalid symbol: $($entry.symbol)" }
    if ($entry.repository -notmatch '^https://github\.com/Windows-Errors/') { throw "Invalid repository route: $($entry.repository)" }
}

$plugin = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'plugins\windows-update-recovery\plugin.json') -Raw | ConvertFrom-Json
$codex = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'plugins\windows-update-recovery\.codex-plugin\plugin.json') -Raw | ConvertFrom-Json
$claude = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'plugins\windows-update-recovery\.claude-plugin\plugin.json') -Raw | ConvertFrom-Json
if (($plugin.name,$codex.name,$claude.name | Select-Object -Unique).Count -ne 1) { throw 'Plugin manifest names differ' }
if (($plugin.version,$codex.version,$claude.version | Select-Object -Unique).Count -ne 1) { throw 'Plugin manifest versions differ' }

if (Get-Command claude -ErrorAction SilentlyContinue) {
    & claude plugin validate (Join-Path $RepositoryRoot 'plugins\windows-update-recovery')
    if ($LASTEXITCODE -ne 0) { throw "Claude validation failed: $LASTEXITCODE" }
}

Write-Output "All structural, routing, portability, and platform manifest checks passed for version $($plugin.version)."
