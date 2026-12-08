<#
.SYNOPSIS
  Finds Android TVs on your local network by scanning for open ADB (5555) and Cast (8009) ports.
.EXAMPLE
  .\scripts\find-tv.ps1
#>
param([int]$TimeoutMs = 2500)

$ips = Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.PrefixOrigin -ne 'WellKnown' -and $_.IPAddress -notlike '169.254.*' -and $_.PrefixLength -ge 24 }
if (-not $ips) { throw 'No local IPv4 network found.' }

foreach ($local in $ips) {
    $prefix = ($local.IPAddress -split '\.')[0..2] -join '.'
    Write-Host "Scanning $prefix.1-254 ..."
    $tasks = foreach ($i in 1..254) {
        foreach ($port in 5555, 8009) {
            $c = New-Object System.Net.Sockets.TcpClient
            [pscustomobject]@{ Ip = "$prefix.$i"; Port = $port; Client = $c; Task = $c.ConnectAsync("$prefix.$i", $port) }
        }
    }
    Start-Sleep -Milliseconds $TimeoutMs
    $open = $tasks | Where-Object { $_.Task.Status -eq 'RanToCompletion' }
    $tasks | ForEach-Object { $_.Client.Dispose() }
    $open | Group-Object Ip | ForEach-Object {
        $ports = ($_.Group.Port | Sort-Object) -join ', '
        $note = if ($_.Group.Port -contains 5555) { 'ADB open - ready to use' } else { 'Cast device - turn on Network debugging to use ADB' }
        Write-Host ("{0,-16} ports {1,-12} {2}" -f $_.Name, $ports, $note) -ForegroundColor Green
    }
}
