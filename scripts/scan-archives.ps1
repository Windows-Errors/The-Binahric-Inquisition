[CmdletBinding()]
param(
    [string[]]$ScanRoot = @('C:\0x800F081F - CBS_E_SOURCE_MISSING','H:\WindowsUpdate-EnterpriseClientSync-Feedback-2026-11-19','H:\_working\WindowsUpdate'),
    [string]$ReportPath = (Join-Path (Split-Path -Parent $PSScriptRoot) 'reports\archive-scan.json')
)

$ErrorActionPreference = 'Stop'
$compressed = @('.zip','.7z','.rar','.tar','.gz')
$servicing = @('.cab','.msu','.wim','.esd')
$archiveExtensions = $compressed + $servicing
$pattern = '(?i)(ghp_[A-Za-z0-9]{20,}|github_pat_[A-Za-z0-9_]{20,}|-----BEGIN [A-Z ]*PRIVATE KEY-----|bearer\s+[A-Za-z0-9._~+/=-]{20,}|AKIA[0-9A-Z]{16}|(?:[?&])sig=[^&\s]+)'
$records = [System.Collections.Generic.List[object]]::new()
$archives = foreach ($root in $ScanRoot) { if (Test-Path -LiteralPath $root) { Get-ChildItem -LiteralPath $root -Recurse -File -Force -ErrorAction SilentlyContinue | Where-Object { $archiveExtensions -contains $_.Extension.ToLowerInvariant() } } }
foreach ($archive in $archives | Sort-Object FullName -Unique) {
    $entries = if ($compressed -contains $archive.Extension.ToLowerInvariant()) { @(& 7z l -slt -- $archive.FullName 2>$null | Where-Object { $_ -like 'Path = *' } | ForEach-Object { $_.Substring(7) }) } else { @() }
    $nested = @($entries | Where-Object { $archiveExtensions -contains ([IO.Path]::GetExtension($_).ToLowerInvariant()) })
    $textEntries = @($entries | Where-Object { $_ -match '(?i)\.(txt|log|json|xml|csv|yaml|yml|md|ps1|cmd|bat|ini|config|mum|manifest|reg|env|properties|toml)$' })
    $contentMode = if ($compressed -contains $archive.Extension.ToLowerInvariant()) { 'text-members-scanned' } else { 'binary-package-inventory-only' }
    $records.Add([pscustomobject]@{archive=$archive.FullName; extension=$archive.Extension.ToLowerInvariant(); size=$archive.Length; nestedArchiveMembers=$nested.Count; textMembers=$textEntries.Count; contentScan=$contentMode; credentialLikeMatches=0; valuesOmitted=$true})
    if ($contentMode -eq 'text-members-scanned') {
        foreach ($entry in ($textEntries | Select-Object -First 200)) {
            $temp = Join-Path ([IO.Path]::GetTempPath()) ("windows-errors-archive-{0}.txt" -f ([guid]::NewGuid()))
            try {
                & 7z x -so -- $archive.FullName $entry 2>$null | Out-File -LiteralPath $temp -Encoding utf8
                $matches = @(Select-String -LiteralPath $temp -Pattern $pattern -AllMatches -ErrorAction SilentlyContinue)
                if ($matches.Count) {
                    $records.Add([pscustomobject]@{archive=$archive.FullName; member=$entry; extension=$archive.Extension.ToLowerInvariant(); size=$archive.Length; contentScan='text-member-match'; nestedArchiveMembers=0; textMembers=1; credentialLikeMatches=$matches.Count; valuesOmitted=$true})
                }
            } finally { Remove-Item -LiteralPath $temp -Force -ErrorAction SilentlyContinue }
        }
    }
}
New-Item -ItemType Directory -Path (Split-Path -Parent $ReportPath) -Force | Out-Null
[pscustomobject]@{
    scannedAt=(Get-Date).ToUniversalTime().ToString('o')
    roots=@($ScanRoot)
    archiveCount=@($archives | Sort-Object FullName -Unique).Count
    compressedContentScanned=@($records | Where-Object contentScan -eq 'text-members-scanned').Count
    servicingPackageInventoryOnly=@($records | Where-Object contentScan -eq 'binary-package-inventory-only').Count
    records=@($records)
    valuesOmitted=$true
} | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath $ReportPath -Encoding utf8NoBOM
Write-Output "Archive scan complete: archives=$(@($archives | Sort-Object FullName -Unique).Count) report=$ReportPath"
