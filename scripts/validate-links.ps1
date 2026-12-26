[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'
$errors = [System.Collections.Generic.List[string]]::new()
$portableFiles = Get-ChildItem -LiteralPath (Join-Path $RepositoryRoot 'plugins') -Recurse -File -Include '*.md','*.json','*.yaml','*.yml','*.ps1'

foreach ($file in $portableFiles) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    if ($text -match '(?im)(?:^|[^`])(?:C:\\|H:\\|/Users/|/home/|C:/|H:/)') {
        $errors.Add("Workstation-specific path in $($file.FullName)")
    }
    if ($text -match '(?i)(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|sk-ant-|BEGIN [A-Z ]*PRIVATE KEY|Bearer\s+[A-Za-z0-9._-]{12,})') {
        $errors.Add("Credential-like material in $($file.FullName)")
    }
    $matches = [regex]::Matches($text, '\[[^\]]+\]\(([^)]+)\)')
    foreach ($match in $matches) {
        $target = $match.Groups[1].Value.Trim()
        if ($target -match '^(https?|mailto|#):') { continue }
        $target = $target.Split('#')[0]
        $target = [uri]::UnescapeDataString($target)
        if ([string]::IsNullOrWhiteSpace($target)) { continue }
        $resolved = Join-Path $file.DirectoryName $target
        if (-not (Test-Path -LiteralPath $resolved)) { $errors.Add("Broken link: $($file.FullName) -> $target") }
    }
}

if ($errors.Count) {
    $errors | ForEach-Object { Write-Error $_ }
    exit 1
}
Write-Output "Portable link/path validation passed for $($portableFiles.Count) files."
