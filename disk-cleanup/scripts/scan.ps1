# scan.ps1 - read-only disk usage scan for the disk-cleanup skill
# Never deletes anything.

[CmdletBinding()]
param(
    [string]$ConfigFile,
    [string[]]$Drives,
    [int]$MinFileSizeMB = 200,
    [switch]$IncludeLargeFiles,
    [string]$OutputPath
)

$scriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
. (Join-Path $scriptDir 'common.ps1')

if (-not $ConfigFile) {
    $ConfigFile = Join-Path (Split-Path -Parent $scriptDir) 'assets\default-paths.json'
}
if (-not $OutputPath) {
    $OutputPath = Join-Path (Get-Location) 'disk-report.json'
}

try { $config = Read-Config $ConfigFile }
catch { Write-Error $_.Exception.Message; exit 1 }

# ---- Drives ----
$driveInfo = @()
$allDrives = Get-PSDrive -PSProvider FileSystem
if ($Drives) {
    # Accept both array binding and comma-separated literals passed via -File.
    $driveList = @($Drives | ForEach-Object { $_ -split ',' } | ForEach-Object { $_.Trim().TrimEnd(':') } | Where-Object { $_ })
    $allDrives = $allDrives | Where-Object { $driveList -contains $_.Name }
}
foreach ($d in $allDrives) {
    $driveInfo += [pscustomobject]@{
        Name    = $d.Name
        UsedGB  = [math]::Round($d.Used / 1GB, 2)
        FreeGB  = [math]::Round($d.Free / 1GB, 2)
        TotalGB = [math]::Round(($d.Used + $d.Free) / 1GB, 2)
    }
}

# ---- Targets ----
$results = @()
foreach ($t in $config.targets) {
    if ($t.type -eq 'recyclebin') {
        $size = Get-RecycleBinSize
        $results += [pscustomobject]@{
            Name = $t.name; Risk = $t.risk; Type = $t.type
            SizeBytes = [int64]$size; SizeMB = [math]::Round($size / 1MB, 1)
            Paths = '(all fixed drives)'
        }
        continue
    }
    $paths = Expand-EnvPaths $t
    $size = [int64]0
    foreach ($p in $paths) {
        $recurse = $false
        if ($t.PSObject.Properties['recurse']) { $recurse = [bool]$t.recurse }
        if ($t.type -eq 'files') { $size += (Get-FilesSize $p $t.include $recurse) }
        else { $size += (Get-PathSize $p) }
    }
    $results += [pscustomobject]@{
        Name = $t.name; Risk = $t.risk; Type = $t.type
        SizeBytes = [int64]$size; SizeMB = [math]::Round($size / 1MB, 1)
        Paths = (($paths | ForEach-Object { $_ }) -join '; ')
    }
}

# ---- Optional large files ----
$largeFiles = @()
if ($IncludeLargeFiles) {
    $threshold = $MinFileSizeMB * 1MB
    $largeFiles = Get-ChildItem -LiteralPath $env:USERPROFILE -File -Recurse -Force -ErrorAction SilentlyContinue |
        Where-Object { $_.Length -ge $threshold } |
        Sort-Object Length -Descending |
        Select-Object -First 100 |
        ForEach-Object { [pscustomobject]@{ MB = [math]::Round($_.Length / 1MB, 1); Path = $_.FullName } }
}

# ---- Report object ----
$report = [pscustomobject]@{
    GeneratedAt = (Get-Date).ToString('s')
    Computer    = $env:COMPUTERNAME
    Drives      = $driveInfo
    Targets     = ($results | Sort-Object Risk, @{Expression='SizeBytes';Descending=$true})
    LargeFiles  = $largeFiles
}
$report | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $OutputPath -Encoding UTF8

# ---- Human summary ----
Write-Output "==== Disk usage ===="
$driveInfo | Format-Table -AutoSize | Out-String | Write-Output

$labels = @{ safe = 'SAFE (pure junk)'; appcache = 'APP CACHE (regenerates)'; confirm = 'CONFIRM (user data)' }
foreach ($risk in @('safe', 'appcache', 'confirm')) {
    $group = $results | Where-Object { $_.Risk -eq $risk -and $_.SizeMB -gt 0 } | Sort-Object SizeMB -Descending
    if (-not $group) { continue }
    $sum = ($group | Measure-Object SizeMB -Sum).Sum
    Write-Output "==== $($labels[$risk])  total $([math]::Round($sum/1024,2)) GB ===="
    $group | Select-Object Name, SizeMB, Paths | Format-Table -AutoSize | Out-String | Write-Output
}

if ($IncludeLargeFiles -and $largeFiles) {
    Write-Output "==== Large files (>= $MinFileSizeMB MB) ===="
    $largeFiles | Format-Table -AutoSize | Out-String | Write-Output
}

Write-Output "JSON report saved to: $OutputPath"
