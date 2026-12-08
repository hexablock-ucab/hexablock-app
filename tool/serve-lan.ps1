<#
.SYNOPSIS
    Runs the app in development mode for the iPhone and this PC's browser, over the local network.
.DESCRIPTION
    Starts two `flutter run -d web-server` from app/, one for the iPhone and one for this PC
    (tool/serve-lan.mjs explains why two), and prints both addresses.
    In the terminal that runs this script, each key reaches both:
        r   hot reload   (both browsers show the change and keep their state)
        R   hot restart  (starts the app again; use it after changing main.dart or initial state)
        q   quit
    Nothing reloads by itself when a file is saved: press r.
    Keep ONE browser tab on each address: a second tab on the same address stops its hot reload.
    If that happens, close the extra tab and run the script again.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tool/serve-lan.ps1
#>
[CmdletBinding()]
param(
    [int]$Port = 8080,
    [int]$PcPort = 8081,
    # Leaves Windows Firewall alone (the port is already open, or only this PC is used).
    [switch]$SkipFirewall
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lan-preview.ps1')

$lan = Get-LanAddress
if (-not $SkipFirewall) {
    Open-PreviewPort -Port $Port -InterfaceIndex $lan.Index -Server 'dart'
}
Write-PreviewAddresses -Address $lan.Address -Adapter $lan.Adapter -Port $Port -PcPort $PcPort
Write-Host '  The first start takes a few minutes. Then: r hot reload, R hot restart, q quit.' -ForegroundColor Green
Write-Host ''

node (Join-Path $PSScriptRoot 'serve-lan.mjs') --phone-port $Port --pc-port $PcPort
