<#
.SYNOPSIS
  Makes a custom launcher (default: Projectivy Launcher) the TV's home screen.
.DESCRIPTION
  If the launcher is not installed, opens its Play Store page on the TV so you can press Install,
  then run this script again. Sets it as the home activity and disables the stock Google TV
  launcher, because Android TV otherwise keeps sending the Home button to the stock one.
  The stock launcher is logged to disabled-packages.log, so restore.ps1 brings it back.
.EXAMPLE
  .\scripts\set-launcher.ps1 -TvIp 192.168.1.50
#>
param(
    [Parameter(Mandatory)][string]$TvIp,
    [int]$Port = 5555,
    [string]$LauncherPackage = 'com.spocky.projengmenu',
    [string]$HomeActivity = 'com.spocky.projengmenu/.ui.home.MainActivity',
    [string]$StockLauncher = 'com.google.android.tvlauncher',
    [string]$Adb
)
. "$PSScriptRoot\common.ps1"

$adbPath = Get-Adb $Adb
$target = "${TvIp}:$Port"
Connect-Tv -AdbPath $adbPath -Target $target

$present = & $adbPath -s $target shell pm list packages $LauncherPackage
if (-not ($present -match [regex]::Escape("package:$LauncherPackage`$"))) {
    & $adbPath -s $target shell am start -a android.intent.action.VIEW -d "market://details?id=$LauncherPackage" | Out-Null
    Write-Host "Opened $LauncherPackage in the TV's Play Store. Press Install on the TV, then run this script again." -ForegroundColor Yellow
    return
}

& $adbPath -s $target shell cmd package set-home-activity $HomeActivity
$r = (& $adbPath -s $target shell pm disable-user --user 0 $StockLauncher 2>&1) -join ' '
if ($r -match 'disabled-user') { Add-Content -Path (Join-Path $RepoRoot 'disabled-packages.log') -Value $StockLauncher -Encoding utf8 }
& $adbPath -s $target shell input keyevent KEYCODE_HOME
Write-Host "Home button now opens $LauncherPackage." -ForegroundColor Green
