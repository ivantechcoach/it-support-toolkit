<#
.SYNOPSIS
    Read-only network diagnostics for Windows support triage.

.DESCRIPTION
    Checks IP configuration, default gateway reachability, DNS resolution
    and HTTPS connectivity, in that order, so a failure points at the layer
    that is broken: device, local network, DNS, or internet service.
    Nothing on the system is changed and no administrator rights are needed.

.PARAMETER TargetHost
    Host name used for the DNS and HTTPS checks. Default: example.com.

.PARAMETER OutputPath
    Optional path to also save the report as a text file.

.EXAMPLE
    .\Test-NetworkDiagnostics.ps1

.EXAMPLE
    .\Test-NetworkDiagnostics.ps1 -TargetHost ivantechcoach.com -OutputPath .\reports\network.txt
#>
[CmdletBinding()]
param(
    [string]$TargetHost = "example.com",
    [string]$OutputPath
)

$lines = New-Object System.Collections.Generic.List[string]
function Add-Line([string]$Text = "") { $lines.Add($Text) }
function Add-Section([string]$Title) {
    Add-Line ""
    Add-Line "== $Title =="
}

Add-Line "IT Support Toolkit - Network Diagnostics (Windows)"
Add-Line "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Add-Line "Computer:  $env:COMPUTERNAME"
Add-Line "Target:    $TargetHost"

Add-Section "IP configuration"
$gateways = @()
try {
    $configs = Get-CimInstance Win32_NetworkAdapterConfiguration -Filter "IPEnabled=true" -ErrorAction Stop
    foreach ($config in $configs) {
        Add-Line "Adapter: $($config.Description)"
        foreach ($ip in $config.IPAddress) { Add-Line "  IP:      $ip" }
        foreach ($gateway in $config.DefaultIPGateway) {
            Add-Line "  Gateway: $gateway"
            $gateways += $gateway
        }
        foreach ($dns in $config.DNSServerSearchOrder) { Add-Line "  DNS:     $dns" }
    }
    if (-not $configs) { Add-Line "No IP-enabled adapters found." }
} catch {
    Add-Line "Could not query network adapters: $($_.Exception.Message)"
}

Add-Section "Default gateway reachability"
if ($gateways.Count -eq 0) {
    Add-Line "No default gateway configured - check cable/Wi-Fi and DHCP."
} else {
    foreach ($gateway in ($gateways | Select-Object -Unique)) {
        $reachable = Test-Connection -ComputerName $gateway -Count 2 -Quiet -ErrorAction SilentlyContinue
        Add-Line ("Gateway {0}: {1}" -f $gateway, $(if ($reachable) { "reachable" } else { "NOT reachable" }))
    }
}

Add-Section "DNS resolution"
try {
    $addresses = [System.Net.Dns]::GetHostAddresses($TargetHost)
    foreach ($address in $addresses) { Add-Line "$TargetHost -> $address" }
} catch {
    Add-Line "DNS resolution failed for ${TargetHost}: $($_.Exception.Message)"
}

Add-Section "HTTPS connectivity"
try {
    $response = Invoke-WebRequest -Uri "https://$TargetHost" -Method Head -UseBasicParsing -TimeoutSec 10 -ErrorAction Stop
    Add-Line "https://$TargetHost responded with HTTP $($response.StatusCode)"
} catch {
    if ($_.Exception.Response) {
        Add-Line "https://$TargetHost responded with HTTP $([int]$_.Exception.Response.StatusCode)"
    } else {
        Add-Line "HTTPS request failed: $($_.Exception.Message)"
    }
}

$report = $lines -join [Environment]::NewLine
Write-Output $report

if ($OutputPath) {
    $directory = Split-Path -Parent $OutputPath
    if ($directory -and -not (Test-Path $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    Set-Content -Path $OutputPath -Value $report -Encoding UTF8
    Write-Output ""
    Write-Output "Report saved to $OutputPath"
}
