<#
.SYNOPSIS
  Disables trackers and bloat on an Android TV over the network, and speeds up animations.
.DESCRIPTION
  Uses `pm disable-user --user 0`: nothing is deleted from the system partition, and every
  package can be re-enabled with restore.ps1 (or a factory reset).
  Every package that gets disabled is logged to disabled-packages.log in the repo folder.
.EXAMPLE
  .\scripts\debloat.ps1 -TvIp 192.168.1.50 -DryRun
  .\scripts\debloat.ps1 -TvIp 192.168.1.50 -IncludeOptional
#>
param(
    [Parameter(Mandatory)][string]$TvIp,
    [int]$Port = 5555,
    [switch]$IncludeOptional,
    [switch]$DryRun,
    [double]$AnimationScale = 0.5,
    [string]$Adb
)
. "$PSScriptRoot\common.ps1"

$adbPath = Get-Adb $Adb
$target = "${TvIp}:$Port"
Connect-Tv -AdbPath $adbPath -Target $target

$lists = @('trackers.txt', 'bloat.txt')
if ($IncludeOptional) { $lists += 'optional.txt' }
$packages = $lists | ForEach-Object { Read-PackageList (Join-Path $RepoRoot "packages\$_") } | Select-Object -Unique

$installed = & $adbPath -s $target shell pm list packages -e | ForEach-Object { $_ -replace '^package:', '' }
$memBefore = Get-MemAvailableMB -AdbPath $adbPath -Target $target
$log = Join-Path $RepoRoot 'disabled-packages.log'

foreach ($p in $packages) {
    if ($installed -notcontains $p) { Write-Host "skip  $p (not installed or already disabled)" -ForegroundColor DarkGray; continue }
    if ($DryRun) { Write-Host "would disable  $p" -ForegroundColor Cyan; continue }
    $r = (& $adbPath -s $target shell pm disable-user --user 0 $p 2>&1) -join ' '
    if ($r -match 'disabled-user') {
        & $adbPath -s $target shell am force-stop $p | Out-Null
        Add-Content -Path $log -Value $p -Encoding utf8
        Write-Host "OK    $p" -ForegroundColor Green
    } else {
        Write-Host "FAIL  $p -> $r" -ForegroundColor Red
    }
}

if (-not $DryRun) {
    $s = $AnimationScale.ToString([Globalization.CultureInfo]::InvariantCulture)
    & $adbPath -s $target shell "settings put global window_animation_scale $s; settings put global transition_animation_scale $s; settings put global animator_duration_scale $s"
    Write-Host "Animations set to ${s}x"
    Start-Sleep -Seconds 5
    $memAfter = Get-MemAvailableMB -AdbPath $adbPath -Target $target
    Write-Host "Free memory: $memBefore MB -> $memAfter MB (restart the TV for the full effect)" -ForegroundColor Green
    Write-Host "Disabled packages are logged in $log. Undo with .\scripts\restore.ps1 -TvIp $TvIp"
}
