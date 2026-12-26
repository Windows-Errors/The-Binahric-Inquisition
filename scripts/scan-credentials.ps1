[CmdletBinding()]
param(
    [string]$RepositoryRoot = (Split-Path -Parent $PSScriptRoot),
    [string[]]$ScanRoot = @(
        (Split-Path -Parent $PSScriptRoot),
        'C:\0x800F081F - CBS_E_SOURCE_MISSING',
        'H:\WindowsUpdate-EnterpriseClientSync-Feedback-2026-11-19',
        'H:\_working\WindowsUpdate'
    ),
    [string[]]$GitRepository = @('C:\0x800F081F - CBS_E_SOURCE_MISSING'),
    [string]$ReportPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'reports\credential-scan.json'),
    [switch]$SkipArchives
)

$ErrorActionPreference = 'Stop'
# Search tools use exit code 1 for a valid search with no matches.
$PSNativeCommandUseErrorActionPreference = $false

function Assert-SearchExitCode([int]$Code, [string]$Operation) {
    if ($Code -ne 0 -and $Code -ne 1) {
        throw "$Operation failed (exit $Code); scan results are incomplete."
    }
    $global:LASTEXITCODE = 0
}
$patterns = @(
    '(?i)(?:ghp_|gho_|ghs_|ghr_|ghu_)[A-Za-z0-9_]{20,}',
    '(?i)github_pat_[A-Za-z0-9_]{20,}',
    '(?i)(?:authorization|proxy-authorization)\s*[:=]\s*(?:bearer|basic)\s+[^\s"'']{12,}',
    '(?i)bearer\s+[A-Za-z0-9._~+/=-]{20,}',
    '(?i)AKIA[0-9A-Z]{16}',
    '(?i)(?:aws_secret_access_key|client_secret|api[_-]?key|access[_-]?token|refresh[_-]?token|password|passwd|private[_-]?key)\s*[:=]\s*[^\s"'']{8,}',
    '(?i)sk-ant-[A-Za-z0-9_-]{20,}',
    '(?i)\bsk-[A-Za-z0-9_-]{20,}',
    '(?i)(?:[?&])sig=([^&\s"'']+)',
    '(?i)-----BEGIN [A-Z ]*PRIVATE KEY-----',
    '(?i)(?:connectionstring|connstr|database_url)\s*[:=]\s*[^\s"'']{12,}'
)
$combinedPattern = ($patterns -join '|')
$findings = [System.Collections.Generic.List[object]]::new()
$scannedFiles = 0
$scannedArchiveMembers = 0
$archiveCount = 0

function Add-Finding([string]$kind, [string]$location, [string]$detail, [int]$count = 1) {
    $script:findings.Add([pscustomobject]@{
        kind = $kind
        location = $location
        detail = $detail
        count = $count
        valuesOmitted = $true
    })
}

foreach ($root in $ScanRoot | Select-Object -Unique) {
    if (-not (Test-Path -LiteralPath $root)) { Add-Finding 'missing-scan-root' $root 'Root did not exist'; continue }
    $glob = '*.{txt,log,json,xml,csv,yaml,yml,md,py,ps1,psm1,psd1,cmd,bat,ini,config,mum,manifest,reg,env,properties,toml}'
    $matches = @(& rg -l -I --hidden --no-ignore --glob '!*.git/objects/**' --glob '!node_modules/**' --glob '!packages/**' --glob $glob --pcre2 $combinedPattern $root 2>$null)
    Assert-SearchExitCode $LASTEXITCODE 'Credential content search'
    $nameMatches = @(& rg -l -I --hidden --no-ignore --glob '!*.git/objects/**' --glob '*env*' --glob '*dump*' --glob '*export*' --glob '*credential*' --glob '*secret*' --glob '*token*' --pcre2 $combinedPattern $root 2>$null)
    Assert-SearchExitCode $LASTEXITCODE 'Credential filename search'
    $allMatches = @($matches + $nameMatches | Select-Object -Unique)
    $scannedFiles += @(Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $_.FullName -notmatch '\\.git\\objects\\|\\node_modules\\|\\packages\\' }).Count
    foreach ($matchPath in $allMatches) { Add-Finding 'working-file' $matchPath 'Credential-like pattern matched; value withheld' 1 }
}

foreach ($repo in $GitRepository | Select-Object -Unique) {
    if (-not (Test-Path -LiteralPath (Join-Path $repo '.git'))) { Add-Finding 'missing-git-repository' $repo 'No .git directory'; continue }
    $commits = @(git -C $repo rev-list --all 2>$null)
    if ($LASTEXITCODE -ne 0) { throw 'Could not enumerate Git history; scan results are incomplete.' }
    $gitattributes = Join-Path $repo '.gitattributes'
    if (Test-Path -LiteralPath $gitattributes) {
        $lfsLines = @(Select-String -LiteralPath $gitattributes -Pattern 'filter=lfs' -ErrorAction SilentlyContinue)
        if ($lfsLines.Count) { Add-Finding 'git-lfs-config' $gitattributes 'LFS rules present; pointer/content scan performed separately' $lfsLines.Count }
    }
    if (Get-Command git-lfs -ErrorAction SilentlyContinue) {
        $lfsOutput = @(git -C $repo lfs ls-files 2>$null)
        if ($lfsOutput.Count) { Add-Finding 'git-lfs-files' $repo 'Git LFS files require content scan by the installed LFS client' $lfsOutput.Count }
    } else {
        Add-Finding 'git-lfs-unavailable' $repo 'git-lfs executable not installed; LFS pointer metadata was checked but hydrated LFS content could not be scanned' 1
    }
    foreach ($commit in $commits) {
        # PCRE is required for the same inline flags and patterns used by ripgrep.
        # File names only: never put matching credential values in logs or temp files.
        $paths = @(git -C $repo grep -I -l -P -e $combinedPattern $commit -- 2>$null)
        Assert-SearchExitCode $LASTEXITCODE 'Git history credential search'
        if ($paths.Count) {
            $filePaths = @($paths | ForEach-Object { $_ -replace '^[^:]+:', '' } | Select-Object -Unique)
            Add-Finding 'git-history' ("{0}@{1}" -f $repo,$commit) ("Credential-like pattern in historical files; files={0}; values withheld" -f (($filePaths -join ', ') -replace '[^A-Za-z0-9_./\\ -]','_')) $filePaths.Count
        }
    }
}

$archiveExtensions = @('.zip','.7z','.rar','.tar','.gz','.cab','.msu','.wim','.esd')
if ($SkipArchives) { $archives = @() } else {
    $archives = foreach ($root in $ScanRoot | Select-Object -Unique) {
        if (Test-Path -LiteralPath $root) { Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $archiveExtensions -contains $_.Extension.ToLowerInvariant() } }
    }
}
foreach ($archive in $archives | Sort-Object FullName -Unique) {
    $archiveCount++
    $list = & 7z l -slt -- $archive.FullName 2>$null
    $entryPaths = @($list | Where-Object { $_ -like 'Path = *' } | ForEach-Object { $_.Substring(7) })
    $nested = @($entryPaths | Where-Object { $archiveExtensions -contains ([IO.Path]::GetExtension($_).ToLowerInvariant()) })
    if ($nested.Count) { Add-Finding 'nested-archive' $archive.FullName 'Archive contains nested archive members; member names recorded without content' $nested.Count }
    $textMembers = @($entryPaths | Where-Object { $_ -match '(?i)\.(txt|log|json|xml|csv|yaml|yml|md|py|ps1|cmd|bat|ini|config|mum|manifest|env|properties|toml)$' } | Select-Object -First 100)
    foreach ($member in $textMembers) {
        $scannedArchiveMembers++
        $temp = Join-Path ([IO.Path]::GetTempPath()) ("windows-errors-archive-scan-{0}.txt" -f ([guid]::NewGuid()))
        try {
            & 7z x -so -- $archive.FullName $member 2>$null | Out-File -LiteralPath $temp -Encoding utf8
            if (Test-Path -LiteralPath $temp) {
                $matches = Select-String -LiteralPath $temp -Pattern $combinedPattern -AllMatches -ErrorAction SilentlyContinue
                if ($matches) { Add-Finding 'archive-member' ("{0}::{1}" -f $archive.FullName,$member) 'Credential-like pattern matched; value withheld' $matches.Count }
            }
        } finally { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
    }
}

New-Item -ItemType Directory -Path (Split-Path -Parent $ReportPath) -Force | Out-Null
[pscustomobject]@{
    scannedAt = (Get-Date).ToUniversalTime().ToString('o')
    roots = @($ScanRoot)
    gitRepositories = @($GitRepository)
    scannedFiles = $scannedFiles
    archives = $archiveCount
    archiveTextMembers = $scannedArchiveMembers
    findings = @($findings)
    valuesOmitted = $true
    notes = @('Revoked GitHub PATs were not reproduced.', 'An unavailable git-lfs binary prevents claiming hydrated LFS-content coverage.', 'Binary payloads are not interpreted as text unless exposed through a supported archive member.')
} | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $ReportPath -Encoding utf8NoBOM

$summary = $findings | Group-Object kind | Sort-Object Name | ForEach-Object { [pscustomobject]@{ kind = $_.Name; count = ($_.Group | Measure-Object count -Sum).Sum } }
Write-Output "Credential scan complete: files=$scannedFiles archives=$archiveCount archiveTextMembers=$scannedArchiveMembers findings=$($findings.Count) report=$ReportPath"
$summary | Format-Table -AutoSize
