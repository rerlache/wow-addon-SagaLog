$ErrorActionPreference = 'Stop'
$root = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$temp = Join-Path ([IO.Path]::GetTempPath()) ('sagalog-release-test-' + [guid]::NewGuid().ToString('N'))

function Expect-Failure([scriptblock]$action) {
    $failed = $false
    try { & $action } catch { $failed = $true }
    if (-not $failed) { throw 'Invalid release input was accepted.' }
}

try {
    New-Item -ItemType Directory -Path $temp | Out-Null
    $fixture = Join-Path $temp 'fixture'
    New-Item -ItemType Directory -Path $fixture | Out-Null
    foreach ($path in @('SagaLog.toc', 'SagaLog.tga', 'LICENSE', 'README.md', 'Core', 'Modules', 'UI', 'Locales', 'Assets')) {
        Copy-Item -LiteralPath (Join-Path $root $path) -Destination $fixture -Recurse
    }
    $toc = Get-Content -LiteralPath (Join-Path $fixture 'SagaLog.toc') -Raw
    if ($toc -notmatch '(?m)^## Version:\s*([0-9]+\.[0-9]+\.[0-9]+)') { throw 'Missing TOC version.' }
    $version = $Matches[1]
    $notes = Join-Path $temp 'notes.md'
    $changelog = Join-Path $fixture 'CHANGELOG.md'
    @"
# Changelog

## Unreleased

## $version-beta.1
### Fixed
- Beta changes.

## $version
### Added
- Stable changes.
"@ | Set-Content -LiteralPath $changelog -Encoding utf8
    foreach ($tag in @("v$version", "v$version-beta.1")) {
        & (Join-Path $PSScriptRoot 'PrepareRelease.ps1') -Tag $tag -OutputPath $notes -Root $fixture
        $text = Get-Content -LiteralPath $notes -Raw
        if ($text -match 'Not part|Unreleased' -or ($tag -like '*beta*' -and $text -notmatch 'Beta changes') -or
            ($tag -notlike '*beta*' -and $text -notmatch 'Stable changes')) {
            throw "Wrong release notes for $tag."
        }
        $archive = Join-Path $temp "$tag.zip"
        & (Join-Path $PSScriptRoot 'Package.ps1') -OutputPath $archive -Root $fixture
    }
    foreach ($tag in @("v$version-alpha", "v$version-beta.01", "v$version-rc.2-extra", 'v999.0.0', "v$version-rc.1")) {
        Expect-Failure { & (Join-Path $PSScriptRoot 'PrepareRelease.ps1') -Tag $tag -OutputPath $notes -Root $fixture }
    }
    [IO.File]::WriteAllText($changelog, "## $version`n### Added`n")
    Expect-Failure { & (Join-Path $PSScriptRoot 'PrepareRelease.ps1') -Tag "v$version" -OutputPath $notes -Root $fixture }
    $tocPath = Join-Path $fixture 'SagaLog.toc'
    foreach ($invalid in @(
        ($toc -replace '(?m)^## SavedVariables:.*$', '## SavedVariables: OtherDB'),
        ($toc -replace '(?m)^## X-Curse-Project-ID:.*$', '## X-Curse-Project-ID:'),
        ($toc + "`nCore\Missing.lua`n")
    )) {
        [IO.File]::WriteAllText($tocPath, $invalid)
        Expect-Failure { & (Join-Path $PSScriptRoot 'ValidateToc.ps1') -Root $fixture }
    }
    [IO.File]::WriteAllText($tocPath, $toc)
    $zip = [IO.Compression.ZipFile]::Open((Join-Path $temp "v$version.zip"), [IO.Compression.ZipArchiveMode]::Update)
    try { ($zip.GetEntry('SagaLog/Assets/HUDIcons.tga')).Delete() } finally { $zip.Dispose() }
    Expect-Failure { & (Join-Path $PSScriptRoot 'ValidatePackage.ps1') -Archive (Join-Path $temp "v$version.zip") -Root $fixture }
    Write-Host 'Release metadata and packaging tests passed.'
} finally {
    if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Recurse -Force }
}
