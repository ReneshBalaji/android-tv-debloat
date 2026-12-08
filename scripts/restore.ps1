<#
.SYNOPSIS
  Re-enables packages disabled by debloat.ps1 / set-launcher.ps1.
.EXAMPLE
  .\scripts\restore.ps1 -TvIp 192.168.1.50                     # everything in disabled-packages.log
  .\scripts\restore.ps1 -TvIp 192.168.1.50 -Package tv.samba.ssm
#>
param(
    [Parameter(Mandatory)][string]$TvIp,
    [int]$Port = 5555,
    [string[]]$Package,
    [string]$List,
    [switch]$ResetAnimations,
    [string]$Adb
)
. "$PSScriptRoot\common.ps1"

$adbPath = Get-Adb $Adb
$target = "${TvIp}:$Port"
Connect-Tv -AdbPath $adbPath -Target $target

if (-not $Package) {
    if (-not $List) { $List = Join-Path $RepoRoot 'disabled-packages.log' }
    if (-not (Test-Path $List)) { throw "No package list found at $List. Pass -Package or -List." }
    $Package = Read-PackageList $List | Select-Object -Unique
}

foreach ($p in $Package) {
    # install-existing brings back a package that was uninstalled for the user; enable re-enables a disabled one.
    & $adbPath -s $target shell cmd package install-existing $p 2>&1 | Out-Null
    $r = (& $adbPath -s $target shell pm enable $p 2>&1) -join ' '
    Write-Host "$p -> $r"
}

if ($ResetAnimations) {
    & $adbPath -s $target shell "settings put global window_animation_scale 1; settings put global transition_animation_scale 1; settings put global animator_duration_scale 1"
    Write-Host 'Animations reset to 1x'
}
