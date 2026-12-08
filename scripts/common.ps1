# Shared helpers, dot-sourced by the other scripts. Windows PowerShell 5.1 compatible.

$RepoRoot = Split-Path -Parent $PSScriptRoot

function Get-Adb {
    param([string]$Adb)
    if ($Adb) {
        if (Test-Path $Adb) { return (Resolve-Path $Adb).Path }
        throw "adb not found at '$Adb'."
    }
    $local = Join-Path $RepoRoot 'platform-tools\adb.exe'
    if (Test-Path $local) { return $local }
    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
    throw "adb not found. Download Android SDK Platform-Tools from https://developer.android.com/tools/releases/platform-tools and unzip it into this repo's folder (so you have .\platform-tools\adb.exe), or put adb on your PATH."
}

function Connect-Tv {
    param([Parameter(Mandatory)][string]$AdbPath, [Parameter(Mandatory)][string]$Target, [int]$TimeoutSec = 90)
    & $AdbPath connect $Target | Out-Host
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    $warned = $false
    while ((Get-Date) -lt $deadline) {
        $state = (& $AdbPath -s $Target get-state 2>$null)
        if ($state -eq 'device') { Write-Host "Connected to $Target" -ForegroundColor Green; return }
        if (-not $warned) {
            Write-Host 'Waiting for the TV... If a "Allow USB debugging?" prompt is on the TV, tick "Always allow" and press Allow.' -ForegroundColor Yellow
            $warned = $true
        }
        Start-Sleep -Seconds 3
        & $AdbPath connect $Target | Out-Null
    }
    throw "Could not connect to $Target. Check that Network debugging is on and the IP is right."
}

function Read-PackageList {
    # One package per line. Anything after '#' is a comment; blank lines are ignored.
    param([Parameter(Mandatory)][string]$Path)
    Get-Content $Path | ForEach-Object { ($_ -split '#')[0].Trim() } | Where-Object { $_ }
}

function Get-MemAvailableMB {
    param([Parameter(Mandatory)][string]$AdbPath, [Parameter(Mandatory)][string]$Target)
    $line = & $AdbPath -s $Target shell "grep MemAvailable /proc/meminfo"
    if ($line -match '(\d+)') { return [math]::Round([int64]$Matches[1] / 1024) }
    return $null
}
