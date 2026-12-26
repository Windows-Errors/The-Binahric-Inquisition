[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string]$RepositoryPath,
    [string]$ReportPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'reports\git-history-scan.json')
)

$ErrorActionPreference = 'Stop'
$patterns = [ordered]@{
    github = 'ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|gho_[A-Za-z0-9]{20,}|ghs_[A-Za-z0-9]{20,}|ghr_[A-Za-z0-9]{20,}|ghu_[A-Za-z0-9]{20,}'
    privateKey = 'BEGIN [A-Z ]*PRIVATE KEY'
    bearer = 'bearer\s+[A-Za-z0-9._~+/=-]{20,}'
    aws = 'AKIA[0-9A-Z]{16}'
    azureSas = '(?i)([?&])sig=[^&\s]+'
}
$commits = @(git -C $RepositoryPath rev-list --all)
$findings = [System.Collections.Generic.List[object]]::new()
foreach ($name in $patterns.Keys) {
    foreach ($commit in $commits) {
        $temp = Join-Path ([IO.Path]::GetTempPath()) ("windows-errors-git-scan-{0}.txt" -f ([guid]::NewGuid()))
        try {
            git -C $RepositoryPath grep -I -n -E $patterns[$name] $commit -- 2>$null | Out-File -LiteralPath $temp -Encoding utf8
            $lines = @(Get-Content -LiteralPath $temp -ErrorAction SilentlyContinue)
            if ($lines.Count) {
                $paths = $lines | ForEach-Object { if ($_ -match '^[^:]+:([^:]+):[0-9]+:') { $Matches[1] } else { '<historical-match>' } } | Select-Object -Unique
                $findings.Add([pscustomobject]@{
                    pattern = $name
                    commit = $commit
                    count = $lines.Count
                    paths = @($paths)
                    valuesOmitted = $true
                })
            }
        } finally { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
    }
}
New-Item -ItemType Directory -Path (Split-Path -Parent $ReportPath) -Force | Out-Null
[pscustomobject]@{
    scannedAt = (Get-Date).ToUniversalTime().ToString('o')
    repository = $RepositoryPath
    commitCount = $commits.Count
    findings = @($findings)
    valuesOmitted = $true
} | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $ReportPath -Encoding utf8NoBOM
Write-Output "Git history scan complete: commits=$($commits.Count) findings=$($findings.Count) report=$ReportPath"
