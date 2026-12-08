# Shared by serve-lan.ps1 and serve-lan-release.ps1: find the PC's address on the
# local network, let the phone reach the preview port and print the addresses.

# The address of the Wi-Fi adapter, or of the first adapter with a gateway.
function Get-LanAddress {
    $connected = @(Get-NetIPConfiguration | Where-Object { $_.IPv4DefaultGateway -and $_.NetAdapter.Status -eq 'Up' })
    $wifi = @($connected | Where-Object { $_.NetAdapter.PhysicalMediaType -match '802\.11' })
    $chosen = @($wifi + $connected) | Select-Object -First 1
    if (-not $chosen) {
        throw 'No network found. Connect the PC to the same Wi-Fi as the phone.'
    }
    [pscustomobject]@{
        Address = @($chosen.IPv4Address)[0].IPAddress
        Adapter = $chosen.InterfaceAlias
        Index   = $chosen.InterfaceIndex
    }
}

# Opens the TCP port to private networks only, asking for administrator rights
# when the rule is missing. -Server is the executable that listens on it.
function Open-PreviewPort([int]$Port, [int]$InterfaceIndex, [string]$Server) {
    $network = Get-NetConnectionProfile -InterfaceIndex $InterfaceIndex -ErrorAction SilentlyContinue
    if ($network -and $network.NetworkCategory -eq 'Public') {
        Write-Warning "Windows treats '$($network.Name)' as a public network, and the port opens on private networks only."
        Write-Warning 'Set it to private (Settings > Network & internet > Wi-Fi > your network > Private network) and run this again.'
    }

    # A block rule wins over any allow rule. Windows adds one when its "allow access?" prompt is dismissed.
    $blocked = @(Get-NetFirewallApplicationFilter -ErrorAction SilentlyContinue |
            Where-Object { $_.Program -like "*\$Server*.exe" } |
            Get-NetFirewallRule |
            Where-Object { $_.Direction -eq 'Inbound' -and $_.Action -eq 'Block' -and $_.Enabled -eq 'True' })
    if ($blocked.Count -gt 0) {
        Write-Warning "Windows Firewall blocks ${Server}: remove the block rule(s) '$($blocked[0].DisplayName)' in 'Windows Defender Firewall with Advanced Security'."
    }

    $name = "HexaBlock web preview (TCP $Port)"
    if (Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue) {
        return
    }
    $create = "New-NetFirewallRule -DisplayName '$name' -Direction Inbound -Protocol TCP -LocalPort $Port -Action Allow -Profile Private | Out-Null"
    Write-Host "Windows Firewall has no rule for port $Port. Creating it needs administrator rights: accept the prompt that appears." -ForegroundColor Yellow
    try {
        Start-Process powershell.exe -Verb RunAs -Wait -ArgumentList "-NoProfile -Command `"$create`""
    }
    catch {
        Write-Warning "The administrator prompt was not accepted: $($_.Exception.Message)"
    }
    if (Get-NetFirewallRule -DisplayName $name -ErrorAction SilentlyContinue) {
        Write-Host "Rule '$name' created (private networks only). Remove it with: Remove-NetFirewallRule -DisplayName '$name'"
    }
    else {
        Write-Warning "The phone may not reach the PC. Run this in an administrator PowerShell: $create"
    }
}

function Write-PreviewAddresses([string]$Address, [string]$Adapter, [int]$Port, [int]$PcPort = $Port) {
    Write-Host ''
    Write-Host "  This PC:  http://localhost:$PcPort"
    Write-Host "  iPhone:   http://${Address}:$Port   (same Wi-Fi; adapter '$Adapter')" -ForegroundColor Cyan
    Write-Host '  On the iPhone, Safari > Share > Add to Home Screen opens it full screen.'
    Write-Host ''
}
