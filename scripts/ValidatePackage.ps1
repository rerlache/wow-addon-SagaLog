[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$Archive,
    [string]$Root = (Join-Path $PSScriptRoot '..')
)
$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path
& (Join-Path $PSScriptRoot 'ValidateToc.ps1') -Root $Root
$zip = [IO.Compression.ZipFile]::OpenRead((Resolve-Path -LiteralPath $Archive).Path)
try {
    $files = @($zip.Entries | Where-Object { $_.Name -ne '' } | ForEach-Object { $_.FullName.Replace('\', '/') })
    if ($files.Count -eq 0 -or @($files | Where-Object { -not $_.StartsWith('SagaLog/', [StringComparison]::Ordinal) }).Count) {
        throw 'Archive must contain only the SagaLog top-level directory.'
    }
    $required = @('SagaLog.toc', 'SagaLog.tga', 'Assets/HUDIcons.tga', 'LICENSE')
    $required += @(Get-Content -LiteralPath (Join-Path $Root 'SagaLog.toc') |
        Where-Object { $_.Trim() -and -not $_.TrimStart().StartsWith('#') } |
        ForEach-Object { $_.Trim().Replace('\', '/') })
    foreach ($directory in @('Core', 'Modules', 'UI', 'Locales')) {
        $required += @(Get-ChildItem -LiteralPath (Join-Path $Root $directory) -File -Recurse |
            ForEach-Object { [IO.Path]::GetRelativePath($Root, $_.FullName).Replace('\', '/') })
    }
    $required += @(Get-ChildItem -LiteralPath (Join-Path $Root 'Assets') -File |
        Where-Object { $_.Extension -in '.tga', '.blp', '.ttf' } |
        ForEach-Object { 'Assets/' + $_.Name })
    foreach ($file in ($required | Select-Object -Unique)) {
        if (@($files | Where-Object { $_ -ceq "SagaLog/$file" }).Count -ne 1) {
            throw "Archive missing or duplicating $file."
        }
    }
    if (@($files | Where-Object { $_ -match '^SagaLog/(\.github|\.vscode|\.venv|scripts|tests?|dist)/' -or $_ -match '\.\./' }).Count) {
        throw 'Archive contains development files or unsafe paths.'
    }
    $tocEntry = $zip.Entries | Where-Object { $_.FullName.Replace('\', '/') -ceq 'SagaLog/SagaLog.toc' }
    $reader = [IO.StreamReader]::new($tocEntry.Open())
    try { $packagedToc = $reader.ReadToEnd() } finally { $reader.Dispose() }
    $sourceToc = Get-Content -LiteralPath (Join-Path $Root 'SagaLog.toc') -Raw
    if (($packagedToc -replace "`r`n", "`n") -cne ($sourceToc -replace "`r`n", "`n")) {
        throw 'Packaged TOC differs from source.'
    }
    foreach ($file in ($required | Select-Object -Unique | Where-Object { $_ -match '\.(tga|blp|png|ttf)$' })) {
        $entry = $zip.Entries | Where-Object { $_.FullName.Replace('\', '/') -ceq "SagaLog/$file" }
        $stream = $entry.Open()
        try {
            $memory = [IO.MemoryStream]::new()
            try {
                $stream.CopyTo($memory)
                $expected = [IO.File]::ReadAllBytes((Join-Path $Root $file))
                if (-not [Linq.Enumerable]::SequenceEqual([byte[]]$memory.ToArray(), [byte[]]$expected)) {
                    throw "Archive asset differs from source: $file"
                }
            } finally { $memory.Dispose() }
        } finally { $stream.Dispose() }
    }
    Write-Host "Archive validated: $Archive"
} finally { $zip.Dispose() }
