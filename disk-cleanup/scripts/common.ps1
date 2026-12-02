# common.ps1 - shared helpers for disk-cleanup skill
# Loaded (dot-sourced) by scan.ps1 and clean.ps1. No side effects at import time.

$ErrorActionPreference = 'SilentlyContinue'

function Expand-EnvPaths {
    param($Target)
    $raw = @()
    if ($Target.PSObject.Properties['paths'] -and $Target.paths) { $raw = @($Target.paths) }
    elseif ($Target.PSObject.Properties['path'] -and $Target.path) { $raw = @($Target.path) }
    $out = @()
    foreach ($r in $raw) {
        $p = [Environment]::ExpandEnvironmentVariables([string]$r)
        if ($p -match '[\*\?]') {
            Get-Item -Path $p -Force -ErrorAction SilentlyContinue | ForEach-Object { $out += $_.FullName }
        }
        elseif (Test-Path -LiteralPath $p) { $out += $p }
    }
    return @($out | Select-Object -Unique)
}

function Get-PathSize {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return [int64]0 }
    $it = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($null -eq $it) { return [int64]0 }
    if ($it.PSIsContainer) {
        $s = (Get-ChildItem -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue |
                Where-Object { -not $_.PSIsContainer } |
                Measure-Object -Property Length -Sum).Sum
    }
    else { $s = $it.Length }
    if ($null -eq $s) { $s = 0 }
    return [int64]$s
}

function Get-FilesSize {
    param([string]$Path, $Include, [bool]$Recurse)
    if (-not (Test-Path -LiteralPath $Path)) { return [int64]0 }
    $items = Get-ChildItem -LiteralPath $Path -File -Force -Recurse:$Recurse -ErrorAction SilentlyContinue
    if ($Include) {
        $pat = @($Include)
        $items = $items | Where-Object {
            $n = $_.Name
            ($pat | Where-Object { $n -like $_ }).Count -gt 0
        }
    }
    $s = ($items | Measure-Object -Property Length -Sum).Sum
    if ($null -eq $s) { $s = 0 }
    return [int64]$s
}

function Get-RecycleBinSize {
    $size = [int64]0
    foreach ($d in (Get-PSDrive -PSProvider FileSystem)) {
        $rb = Join-Path $d.Root '$Recycle.Bin'
        $size += (Get-PathSize $rb)
    }
    return $size
}

function Test-ProtectedPath {
    param([string]$Path)
    $critical = @(
        $env:USERPROFILE,
        $env:SystemRoot,
        $env:LOCALAPPDATA,
        $env:APPDATA,
        (Join-Path $env:USERPROFILE 'Documents'),
        (Join-Path $env:USERPROFILE 'Desktop'),
        (Join-Path $env:USERPROFILE 'Downloads')
    )
    $norm = $Path.TrimEnd('\').ToLower()
    if ($norm -match '^[a-z]:$') { return $true }
    foreach ($c in $critical) {
        if ($c -and $norm -eq $c.TrimEnd('\').ToLower()) { return $true }
    }
    return $false
}

function Invoke-CleanTarget {
    param([string]$Path, [string]$Type, $Include, [bool]$Recurse)

    if ($Type -eq 'recyclebin') {
        try { Clear-RecycleBin -Force -Confirm:$false -ErrorAction SilentlyContinue } catch { }
        return
    }

    if (-not (Test-Path -LiteralPath $Path)) { return }

    if ($Type -eq 'files') {
        $items = Get-ChildItem -LiteralPath $Path -File -Force -Recurse:$Recurse -ErrorAction SilentlyContinue
        if ($Include) {
            $pat = @($Include)
            $items = $items | Where-Object {
                $n = $_.Name
                ($pat | Where-Object { $n -like $_ }).Count -gt 0
            }
        }
        foreach ($f in $items) { Remove-Item -LiteralPath $f.FullName -Force -ErrorAction SilentlyContinue }
        return
    }

    if (Test-ProtectedPath $Path) { return }

    if ($Type -eq 'dirContents') {
        $children = Get-ChildItem -LiteralPath $Path -Force -ErrorAction SilentlyContinue
        foreach ($c in $children) { Remove-Item -LiteralPath $c.FullName -Recurse -Force -ErrorAction SilentlyContinue }
        return
    }

    if ($Type -eq 'path') {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
        return
    }
}

function Read-Config {
    param([string]$ConfigFile)
    if (-not (Test-Path -LiteralPath $ConfigFile)) {
        throw "Config not found: $ConfigFile"
    }
    $raw = Get-Content -LiteralPath $ConfigFile -Raw -Encoding UTF8
    return ($raw | ConvertFrom-Json)
}
