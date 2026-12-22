[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Tag,
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$Root = (Join-Path $PSScriptRoot '..')
)

$ErrorActionPreference = 'Stop'
& (Join-Path $PSScriptRoot 'ValidateToc.ps1') -Root $Root
$number = '(0|[1-9][0-9]*)'
if ($Tag -cnotmatch "^v(?<base>$number\.$number\.$number)(-(alpha|beta|rc)\.$number)?$") {
    throw "Invalid release tag: $Tag"
}
$base = $Matches.base
$version = $Tag.Substring(1)
$toc = Get-Content -LiteralPath (Join-Path $Root 'SagaLog.toc') -Raw
if ($toc -cnotmatch "(?m)^## Version:\s*$([regex]::Escape($base))\s*$") {
    throw "Tag $Tag does not match the TOC version."
}
$changelog = @(Get-Content -LiteralPath (Join-Path $Root 'CHANGELOG.md'))
$heading = '^##\s+' + [regex]::Escape($version) + '(?:\s+-\s+\d{4}-\d{2}-\d{2})?\s*$'
$indices = @(for ($i = 0; $i -lt $changelog.Count; $i++) {
    if ($changelog[$i] -cmatch $heading) { $i }
})
if ($indices.Count -ne 1) { throw "Expected one CHANGELOG section for $version." }
$start = $indices[0] + 1
$end = $start
while ($end -lt $changelog.Count -and $changelog[$end] -notmatch '^##\s+') { $end++ }
$section = @($changelog[$start..($end - 1)])
$notes = ($section -join "`n").Trim()
if (-not @($section | Where-Object { $_ -match '^\s*[-*]\s+\S' }).Count) {
    throw "CHANGELOG section for $version has no release notes."
}
[System.IO.File]::WriteAllText([IO.Path]::GetFullPath($OutputPath), $notes + "`n", [Text.UTF8Encoding]::new($false))
Write-Host "Release metadata for $Tag validated."
