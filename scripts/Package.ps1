[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$OutputPath,
    [string]$Root = (Join-Path $PSScriptRoot '..')
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path
& (Join-Path $PSScriptRoot 'ValidateToc.ps1') -Root $Root
$stage = Join-Path ([IO.Path]::GetTempPath()) ('sagalog-package-' + [guid]::NewGuid().ToString('N'))
try {
    $addon = Join-Path $stage 'SagaLog'
    New-Item -ItemType Directory -Path $addon -Force | Out-Null
    foreach ($path in @('SagaLog.toc', 'SagaLog.tga', 'LICENSE', 'README.md', 'CHANGELOG.md', 'Core', 'Modules', 'UI', 'Locales')) {
        Copy-Item -LiteralPath (Join-Path $Root $path) -Destination $addon -Recurse
    }
    New-Item -ItemType Directory -Path (Join-Path $addon 'Assets') | Out-Null
    Get-ChildItem -LiteralPath (Join-Path $Root 'Assets') -File |
        Where-Object { $_.Extension -in '.tga', '.blp', '.ttf' } |
        Copy-Item -Destination (Join-Path $addon 'Assets')
    $absolute = [IO.Path]::GetFullPath($OutputPath)
    Compress-Archive -LiteralPath $addon -DestinationPath $absolute -Force
    & (Join-Path $PSScriptRoot 'ValidatePackage.ps1') -Archive $absolute -Root $Root
}
finally {
    if (Test-Path -LiteralPath $stage) { Remove-Item -LiteralPath $stage -Recurse -Force }
}
