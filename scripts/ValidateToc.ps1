[CmdletBinding()]
param([string]$Root = (Join-Path $PSScriptRoot '..'))

$ErrorActionPreference = 'Stop'
$Root = (Resolve-Path -LiteralPath $Root).Path
$lines = @(Get-Content -LiteralPath (Join-Path $Root 'SagaLog.toc'))

function Require-Metadata([string]$name, [string]$pattern) {
    $entries = @($lines | Where-Object { $_ -cmatch "^## ${name}:" })
    if ($entries.Count -ne 1 -or $entries[0] -cnotmatch "^## ${name}:\s*${pattern}\s*$") {
        throw "TOC must contain exactly one valid $name directive."
    }
}

Require-Metadata 'Interface' '[0-9]+'
Require-Metadata 'Version' '(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)'
Require-Metadata 'X-Curse-Project-ID' '[1-9][0-9]*'
Require-Metadata 'SavedVariables' 'SagaLogDB'
if (@($lines | Where-Object { $_ -cmatch '^## SavedVariablesPerCharacter:' }).Count -ne 0) {
    throw 'Unexpected per-character SavedVariables directive.'
}
$seen = @{}
$references = @($lines | Where-Object { $_.Trim() -and -not $_.TrimStart().StartsWith('#') })
if ($references.Count -eq 0) { throw 'TOC has no file references.' }
foreach ($line in $references) {
    $file = $line.Trim().Replace('\', '/')
    if ($file -notmatch '^[A-Za-z0-9_/-]+\.(lua|xml)$' -or $file.Contains('..')) {
        throw "Invalid TOC reference: $line"
    }
    if ($seen.ContainsKey($file)) { throw "Duplicate TOC reference: $file" }
    $seen[$file] = $true
    if (-not (Test-Path -LiteralPath (Join-Path $Root $file) -PathType Leaf)) {
        throw "Missing TOC reference: $file"
    }
}
Write-Host 'TOC validation passed.'
