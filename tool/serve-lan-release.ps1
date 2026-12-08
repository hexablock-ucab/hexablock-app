<#
.SYNOPSIS
    Builds the optimized web app and serves it on the local network.
.DESCRIPTION
    Use it to judge performance and animations: the development mode of serve-lan.ps1 is
    noticeably slower, above all in Safari. There is no hot reload: run it again after a change.
    Ctrl+C stops the server.
.EXAMPLE
    powershell -ExecutionPolicy Bypass -File tool/serve-lan-release.ps1
#>
[CmdletBinding()]
param(
    [int]$Port = 8080,
    [switch]$SkipFirewall,
    # Serves the build that is already in app/build/web.
    [switch]$SkipBuild
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lan-preview.ps1')

$app = Join-Path $PSScriptRoot '..\app'
if (-not $SkipBuild) {
    Push-Location $app
    try {
        flutter build web --release --no-web-resources-cdn
        if ($LASTEXITCODE -ne 0) { throw 'flutter build web failed.' }
    }
    finally {
        Pop-Location
    }
}

$lan = Get-LanAddress
if (-not $SkipFirewall) {
    Open-PreviewPort -Port $Port -InterfaceIndex $lan.Index -Server 'node'
}
Write-PreviewAddresses -Address $lan.Address -Adapter $lan.Adapter -Port $Port

node (Join-Path $PSScriptRoot 'serve-web.mjs') (Join-Path $app 'build\web') --port $Port
