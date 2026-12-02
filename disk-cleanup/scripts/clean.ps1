# clean.ps1 - guarded cleanup for the disk-cleanup skill
# Dry-run by default. Deletion only happens with -Execute.

[CmdletBinding()]
param(
    [string]$ConfigFile,
    [string[]]$Categories = @(),   # safe | appcache | confirm
    [string[]]$Targets = @(),      # target names from config
    [switch]$Execute,
    [string]$LogPath
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'common.ps1')

if (-not $ConfigFile) {
    $ConfigFile = Join-Path (Split-Path -Parent $scriptDir) 'assets\default-paths.json'
}
if (-not $LogPath) {
    $LogPath = Join-Path (Get-Location) 'disk-cleanup.log'
}

if (-not $Categories -and -not $Targets) {
    Write-Error "Refusing to run: provide -Categories (safe|appcache|confirm) and/or -Targets <name>. Nothing was deleted."
    exit 1
}

try { $config = Read-Config $ConfigFile }
catch { Write-Error $_.Exception.Message; exit 1 }

$validCats = @('safe', 'appcache', 'confirm')
# Accept both array binding and comma-separated literals passed via -File.
$Categories = @($Categories | ForEach-Object { $_ -split ',' } |
        ForEach-Object { $_.Trim().ToLower() } |
        Where-Object { $_ -and ($validCats -contains $_) } |
        Select-Object -Unique)
$Targets = @($Targets | ForEach-Object { $_ -split ',' } |
        ForEach-Object { $_.Trim() } |
        Where-Object { $_ } |
        Select-Object -Unique)

$selected = @()
foreach ($t in $config.targets) {
    if ($t.risk -eq 'never') { continue }
    $byCat = ($Categories.Count -gt 0) -and ($Categories -contains $t.risk)
    $byName = ($Targets.Count -gt 0) -and ($Targets -contains $t.name)
    if ($byCat -or $byName) { $selected += $t }
}

if (-not $selected) {
    Write-Output "No matching targets. Nothing to do."
    exit 0
}

$freeBefore = @{}
foreach ($d in (Get-PSDrive -PSProvider FileSystem)) { $freeBefore[$d.Name] = $d.Free }

$mode = if ($Execute) { 'EXECUTE' } else { 'DRY-RUN' }
Write-Output "==== disk-cleanup [$mode] ===="
Write-Output ("Targets: " + (($selected | ForEach-Object { $_.name }) -join ', '))
Write-Output ''

$totalBytes = [int64]0
$lines = @()
foreach ($t in $selected) {
    if ($t.risk -eq 'never') { continue }

    if ($t.type -eq 'recyclebin') {
        $size = Get-RecycleBinSize
        if ($Execute) { Invoke-CleanTarget -Path '' -Type 'recyclebin' }
        $totalBytes += $size
        $line = "{0,10:N1} MB  [{1}] {2}" -f ($size / 1MB), $t.risk, $t.name
        Write-Output $line; $lines += $line
        continue
    }

    $paths = Expand-EnvPaths $t
    $size = [int64]0
    $recurse = $false
    if ($t.PSObject.Properties['recurse']) { $recurse = [bool]$t.recurse }

    foreach ($p in $paths) {
        if ($t.type -eq 'files') {
            $size += (Get-FilesSize $p $t.include $recurse)
            if ($Execute) { Invoke-CleanTarget -Path $p -Type 'files' -Include $t.include -Recurse $recurse }
        }
        else {
            $ps = Get-PathSize $p
            $size += $ps
            if ($Execute) {
                if (Test-ProtectedPath $p) {
                    $w = "SKIP (protected path): $p"
                    Write-Output $w; $lines += $w
                }
                else { Invoke-CleanTarget -Path $p -Type $t.type }
            }
        }
    }

    $totalBytes += $size
    $line = "{0,10:N1} MB  [{1}] {2}" -f ($size / 1MB), $t.risk, $t.name
    Write-Output $line; $lines += $line
}

Write-Output ''
Write-Output ("TOTAL candidate: {0:N2} GB" -f ($totalBytes / 1GB))

if ($Execute) {
    $freeAfter = @{}
    foreach ($d in (Get-PSDrive -PSProvider FileSystem)) { $freeAfter[$d.Name] = $d.Free }
    Write-Output ''
    Write-Output '==== Free space change ===='
    foreach ($name in $freeBefore.Keys) {
        $delta = ($freeAfter[$name] - $freeBefore[$name]) / 1GB
        if ([math]::Abs($delta) -ge 0.01) {
            Write-Output ("{0}: {1:N2} GB -> {2:N2} GB  (freed {3:N2} GB)" -f `
                $name, ($freeBefore[$name] / 1GB), ($freeAfter[$name] / 1GB), $delta)
        }
    }
}
else {
    Write-Output 'Dry-run only. Re-run with -Execute after the user confirms the categories above.'
}

# ---- Log ----
$logHeader = "[{0}] mode=$mode targets={1}" -f (Get-Date).ToString('s'), (($selected | ForEach-Object { $_.name }) -join ',')
Add-Content -LiteralPath $LogPath -Value $logHeader -Encoding UTF8
Add-Content -LiteralPath $LogPath -Value ($lines -join "`r`n") -Encoding UTF8
