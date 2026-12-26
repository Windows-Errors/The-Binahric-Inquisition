[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$sourceRoot = Join-Path $RepositoryRoot 'source'
$pluginRoot = Join-Path $RepositoryRoot 'plugins\windows-update-recovery'
$catalogPath = Join-Path $sourceRoot 'skills\catalog.json'
$catalog = Get-Content -LiteralPath $catalogPath -Raw | ConvertFrom-Json
$version = [string]$catalog.frameworkVersion

foreach ($skill in $catalog.skills) {
    $sourcePath = Join-Path $sourceRoot $skill.source
    if (-not (Test-Path -LiteralPath $sourcePath)) { throw "Missing canonical skill source: $($skill.source)" }
    $destination = Join-Path $pluginRoot ("skills\{0}\SKILL.md" -f $skill.name)
    $directory = Split-Path -Parent $destination
    New-Item -ItemType Directory -Path $directory -Force | Out-Null
    $body = Get-Content -LiteralPath $sourcePath -Raw
    $frontMatter = @(
        '---',
        "name: $($skill.name)",
        "description: $($skill.description)",
        "metadata:",
        "  generated-from: $($skill.source)",
        "  framework-version: $version",
        '---',
        '',
        $body.Trim(),
        ''
    ) -join "`r`n"
    Set-Content -LiteralPath $destination -Value $frontMatter -Encoding utf8NoBOM
}

$referencesSource = Join-Path $sourceRoot 'references'
$referencesDestination = Join-Path $pluginRoot 'references'
if (Test-Path -LiteralPath $referencesSource) {
    New-Item -ItemType Directory -Path $referencesDestination -Force | Out-Null
    Get-ChildItem -LiteralPath $referencesSource -File -Recurse | Where-Object { $_.Extension -ne '.pyc' -and $_.DirectoryName -notmatch '[/\\]__pycache__(?:[/\\]|$)' } | ForEach-Object {
        $relative = $_.FullName.Substring($referencesSource.Length).TrimStart('\')
        $destination = Join-Path $referencesDestination $relative
        New-Item -ItemType Directory -Path (Split-Path -Parent $destination) -Force | Out-Null
        Copy-Item -LiteralPath $_.FullName -Destination $destination -Force
    }
}

$manifestPaths = @(
    (Join-Path $pluginRoot 'plugin.json'),
    (Join-Path $pluginRoot '.codex-plugin\plugin.json'),
    (Join-Path $pluginRoot '.claude-plugin\plugin.json')
)
foreach ($manifestPath in $manifestPaths) {
    $manifest = Get-Content -LiteralPath $manifestPath -Raw | ConvertFrom-Json
    $manifest.version = $version
    $manifest | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $manifestPath -Encoding utf8NoBOM
}

$marketplacePaths = @(
    (Join-Path $RepositoryRoot '.agents\plugins\marketplace.json'),
    (Join-Path $RepositoryRoot '.claude-plugin\marketplace.json')
)
foreach ($marketplacePath in $marketplacePaths) {
    $marketplace = Get-Content -LiteralPath $marketplacePath -Raw | ConvertFrom-Json
    $entry = @($marketplace.plugins | Where-Object name -eq 'windows-update-recovery') | Select-Object -First 1
    if ($entry) {
        if ($entry.PSObject.Properties.Name -contains 'version') {
            $entry.version = $version
        } else {
            $entry | Add-Member -NotePropertyName version -NotePropertyValue $version
        }
    }
    $marketplace | ConvertTo-Json -Depth 20 | Set-Content -LiteralPath $marketplacePath -Encoding utf8NoBOM
}

Write-Output "Rendered $($catalog.skills.Count) canonical skills into the Codex/Claude package at version $version."
