# Builds X4 cat/dat archives for qz_mod_empire.
# Output layout (each distribution folder is a complete, ready-to-install extension):
#   build\global\  - content.xml + ext_01.cat|dat (content) + ext_02.cat|dat (EN texts + voice_global)
#   build\ru\      - content.xml + ext_01.cat|dat (content) + ext_02.cat|dat (RU voice voice_ru + t/0001-l007.xml + t/0001.xml)
#
# ext_01 is packed once and copied into both distributions, so both archives are byte-identical.
#
# Usage: powershell -ExecutionPolicy Bypass -File scripts\build.ps1
# content.xml is taken from the repo root and copied into each distribution folder.

param(
    [string]$RepoRoot = (Split-Path -Parent $PSScriptRoot)
)

$ErrorActionPreference = 'Stop'

$BuildDir = Join-Path $RepoRoot 'build'

function Get-FileTimestamp {
    param([string]$Path)
    return [long]([DateTimeOffset]::new((Get-Item -LiteralPath $Path).LastWriteTimeUtc).ToUnixTimeSeconds())
}

function Get-Md5Hex {
    param([string]$Path)
    $md5 = [System.Security.Cryptography.MD5]::Create()
    try {
        $fs = [System.IO.File]::OpenRead($Path)
        try {
            $hash = $md5.ComputeHash($fs)
            return ([System.BitConverter]::ToString($hash) -replace '-', '').ToLowerInvariant()
        } finally {
            $fs.Dispose()
        }
    } finally {
        $md5.Dispose()
    }
}

# Packs files (relative path -> absolute path, sorted) into cat/dat at $OutDir with prefix $CatName.
function Write-CatDat {
    param(
        [string]$OutDir,
        [string]$CatName,
        [hashtable]$Files
    )

    $catPath = Join-Path $OutDir ($CatName + '.cat')
    $datPath = Join-Path $OutDir ($CatName + '.dat')

    $catSb = New-Object System.Text.StringBuilder
    $datParts = New-Object System.Collections.Generic.List[byte]

    foreach ($rel in ($Files.Keys | Sort-Object)) {
        $abs = $Files[$rel]
        $size = (Get-Item -LiteralPath $abs).Length
        $ts = Get-FileTimestamp $abs
        $md5 = Get-Md5Hex $abs
        [void]$catSb.AppendLine(('{0} {1} {2} {3}' -f $rel, $size, $ts, $md5))
        $datParts.AddRange([System.IO.File]::ReadAllBytes($abs))
    }

    [System.IO.File]::WriteAllText($catPath, $catSb.ToString(), [System.Text.Encoding]::ASCII)
    [System.IO.File]::WriteAllBytes($datPath, $datParts.ToArray())
    Write-Output ('{0}: {1} files, {2} bytes' -f $catPath, $Files.Count, (Get-Item -LiteralPath $datPath).Length)
}

# Collect files under $SrcRoot into hashtable rel->abs, excluding audio and keeping relative path prefixed by $Prefix.
function Add-Tree {
    param(
        [hashtable]$Files,
        [string]$SrcRoot,
        [string]$Prefix,
        [string[]]$ExcludeExt = @()
    )
    if (-not (Test-Path -LiteralPath $SrcRoot)) { return }
    Get-ChildItem -LiteralPath $SrcRoot -Recurse -File | ForEach-Object {
        $rel = $Prefix + $_.FullName.Substring($SrcRoot.Length).TrimStart('\').Replace('\', '/')
        $ext = $_.Extension.ToLowerInvariant()
        if ($ExcludeExt -notcontains $ext) {
            $Files[$rel] = $_.FullName
        }
    }
}

Write-Output ('Repo root: ' + $RepoRoot)

# Clean previous build artifacts (create the output dir on a fresh clone).
if (-not (Test-Path -LiteralPath $BuildDir)) {
    New-Item -ItemType Directory -Path $BuildDir -Force | Out-Null
}
Get-ChildItem -LiteralPath $BuildDir -Recurse -File |
    Remove-Item -Force
Get-ChildItem -LiteralPath $BuildDir -Directory -ErrorAction SilentlyContinue |
    Remove-Item -Recurse -Force

# Shared content archive: packed once, then placed into every distribution.
$contentFiles = @{}
Add-Tree $contentFiles (Join-Path $RepoRoot 'assets') 'assets/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'extensions') 'extensions/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'aiscripts') 'aiscripts/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'index') 'index/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'libraries') 'libraries/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'maps') 'maps/'
Add-Tree $contentFiles (Join-Path $RepoRoot 'md') 'md/'

$stagingDir = Join-Path $BuildDir '_stage'
New-Item -ItemType Directory -Path $stagingDir -Force | Out-Null
Write-CatDat $stagingDir 'ext_01' $contentFiles

# Global (EN) texts and voice.
$globalFiles = @{}
Add-Tree $globalFiles (Join-Path $RepoRoot 't') 't/'
Add-Tree $globalFiles (Join-Path $RepoRoot 'voice_global') 'voice/'

# Russian texts and voice.
$ruFiles = @{}
Add-Tree $ruFiles (Join-Path $RepoRoot 't') 't/'
Add-Tree $ruFiles (Join-Path $RepoRoot 'voice_ru') 'voice/'

foreach ($dist in @(
    @{ Name = 'global'; Files = $globalFiles },
    @{ Name = 'ru';     Files = $ruFiles }
)) {
    $distDir = Join-Path $BuildDir $dist.Name
    New-Item -ItemType Directory -Path $distDir -Force | Out-Null
    Copy-Item -LiteralPath (Join-Path $RepoRoot 'content.xml') -Destination (Join-Path $distDir 'content.xml') -Force
    Copy-Item -LiteralPath (Join-Path $stagingDir 'ext_01.cat') -Destination (Join-Path $distDir 'ext_01.cat') -Force
    Copy-Item -LiteralPath (Join-Path $stagingDir 'ext_01.dat') -Destination (Join-Path $distDir 'ext_01.dat') -Force
    Write-CatDat $distDir 'ext_02' $dist.Files
}

Remove-Item -LiteralPath $stagingDir -Recurse -Force

Write-Output 'Build complete.'
