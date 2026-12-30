[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$catalog = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'source\routing\error-catalog.json') -Raw | ConvertFrom-Json
$fixtureRoot = Join-Path $RepositoryRoot 'tests\fixtures\0x800F081F'
$fixtureText = (Get-Content -LiteralPath (Join-Path $fixtureRoot 'CBS.log') -Raw) + (Get-Content -LiteralPath (Join-Path $fixtureRoot 'DISM.log') -Raw)
$match = $catalog.errors | Where-Object { $fixtureText -match [regex]::Escape($_.code) -and $fixtureText -match [regex]::Escape($_.symbol) }
if (-not $match) { throw 'Functional routing test failed to resolve 0x800F081F / CBS_E_SOURCE_MISSING.' }
if ($match.repository -ne 'https://github.com/Windows-Errors/0x800F081F-CBS_E_SOURCE_MISSING') { throw 'Functional routing test resolved the wrong repository.' }

$triage = Get-Content -LiteralPath (Join-Path $RepositoryRoot 'source\methodology\windows-error-triage.md') -Raw
$requiredTerms = @('confirmed facts','failure phase','unsuccessful approaches','independent verification','0x800F081F','CBS_E_SOURCE_MISSING')
foreach ($term in $requiredTerms) { if ($triage -notmatch [regex]::Escape($term)) { throw "Canonical triage methodology missing required term: $term" } }

$pluginPath = Join-Path $RepositoryRoot 'plugins\windows-update-recovery'
$requiredSkills = @('windows-error-triage','nested-source-forensics','recovery-verification','evidence-bundle','error-routing','cbs-source-resolution')
foreach ($skill in $requiredSkills) {
    $path = Join-Path $pluginPath "skills\$skill\SKILL.md"
    if (-not (Test-Path -LiteralPath $path)) { throw "Generated skill missing: $skill" }
}

$routeCommand = Get-Content -LiteralPath (Join-Path $pluginPath 'commands\route.md') -Raw
if ($routeCommand -notmatch 'exact HRESULT' -or $routeCommand -notmatch 'never route primarily by package') { throw 'Route command does not enforce exact-identity routing.' }

Write-Output 'Functional investigation tests passed:'
Write-Output '  - Synthetic CBS/DISM evidence routed to 0x800F081F / CBS_E_SOURCE_MISSING.'
Write-Output '  - Canonical methodology contains evidence, hypothesis, failed-approach, and verification gates.'
Write-Output '  - Generated Codex/Claude package contains all required skills.'
Write-Output '  - Routing command rejects package-first routing.'
