<#
.SYNOPSIS
  Presses remote-control buttons on the TV from your PC and saves a screenshot afterwards.
.DESCRIPTION
  Injects raw key events into the TV's IR remote input device, so apps see them exactly like the
  real remote (including press-and-hold, which `adb shell input keyevent` cannot do reliably).
  Keys: u d l r ok back home hold   (hold = press and hold OK, opens context menus)
  Repeat a key with name*N, e.g. d*3.

  The default device (/dev/input/event0) and scan codes are for Sony Bravia / MediaTek TVs.
  On other TVs, find the remote's device with:  adb shell getevent -i
  and its key codes in /vendor/usr/keylayout/<device-name>.kl
.EXAMPLE
  .\scripts\tv-remote.ps1 -TvIp 192.168.1.50 -Keys home,'d*2',ok
  .\scripts\tv-remote.ps1 -TvIp 192.168.1.50 -Keys hold -Out .\screenshots\menu.png
#>
param(
    [Parameter(Mandatory)][string]$TvIp,
    [int]$Port = 5555,
    [string[]]$Keys = @(),
    [string]$Device = '/dev/input/event0',
    [int]$Wait = 1000,
    [string]$Out,
    [switch]$NoScreenshot,
    [string]$Adb
)
. "$PSScriptRoot\common.ps1"

$adbPath = Get-Adb $Adb
$target = "${TvIp}:$Port"
& $adbPath connect $target | Out-Null

# Linux scan codes from the remote's keylayout file.
$map = @{ u = 103; d = 108; l = 105; r = 106; ok = 353; back = 158; home = 172 }

foreach ($k in $Keys) {
    $n = 1; $name = $k
    if ($k -match '^(\w+)\*(\d+)$') { $name = $Matches[1]; $n = [int]$Matches[2] }
    for ($i = 0; $i -lt $n; $i++) {
        if ($name -eq 'hold') {
            # Hold OK for 1.2 s, then give the menu time to open; presses sent during its animation get dropped.
            & $adbPath -s $target shell "sendevent $Device 1 353 1; sendevent $Device 0 0 0; sleep 1.2; sendevent $Device 1 353 0; sendevent $Device 0 0 0; sleep 2"
        } elseif ($map.ContainsKey($name)) {
            # A real press needs ~0.1 s between down and up, and a gap before the next one, or the TV ignores it.
            $c = $map[$name]
            & $adbPath -s $target shell "sendevent $Device 1 $c 1; sendevent $Device 0 0 0; sleep 0.1; sendevent $Device 1 $c 0; sendevent $Device 0 0 0; sleep 0.9"
        } else {
            throw "Unknown key '$name'. Use: u d l r ok back home hold"
        }
    }
}

if ($NoScreenshot) { return }
Start-Sleep -Milliseconds $Wait
if (-not $Out) {
    $dir = Join-Path $RepoRoot 'screenshots'
    New-Item -ItemType Directory -Force $dir | Out-Null
    $Out = Join-Path $dir ("tv-{0:yyyyMMdd-HHmmss}.png" -f (Get-Date))
}
& $adbPath -s $target shell screencap -p /sdcard/tv-remote.png
& $adbPath -s $target pull /sdcard/tv-remote.png $Out | Out-Null
& $adbPath -s $target shell rm /sdcard/tv-remote.png
Write-Host "Screenshot: $Out"
