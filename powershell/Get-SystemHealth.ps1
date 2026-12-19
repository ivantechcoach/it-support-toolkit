<#
.SYNOPSIS
    Read-only system health report for Windows support triage.

.DESCRIPTION
    Collects OS, uptime, CPU, memory, disk and top-process information and
    prints a plain-text report suitable for attaching to a support ticket.
    Nothing on the system is changed and no administrator rights are needed.

.PARAMETER OutputPath
    Optional path to also save the report as a text file.

.EXAMPLE
    .\Get-SystemHealth.ps1

.EXAMPLE
    .\Get-SystemHealth.ps1 -OutputPath .\reports\health.txt
#>
[CmdletBinding()]
param(
    [string]$OutputPath
)

$lines = New-Object System.Collections.Generic.List[string]
function Add-Line([string]$Text = "") { $lines.Add($Text) }
function Add-Section([string]$Title) {
    Add-Line ""
    Add-Line "== $Title =="
}

Add-Line "IT Support Toolkit - System Health (Windows)"
Add-Line "Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')"
Add-Line "Computer:  $env:COMPUTERNAME"
Add-Line "User:      $env:USERNAME"

Add-Section "Operating system"
try {
    $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop
    Add-Line "Caption:      $($os.Caption)"
    Add-Line "Version:      $($os.Version) (build $($os.BuildNumber))"
    Add-Line "Architecture: $($os.OSArchitecture)"
    $uptime = (Get-Date) - $os.LastBootUpTime
    Add-Line ("Last boot:    {0} (uptime {1}d {2}h {3}m)" -f $os.LastBootUpTime, $uptime.Days, $uptime.Hours, $uptime.Minutes)
    $totalRamGb = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    $freeRamGb = [math]::Round($os.FreePhysicalMemory / 1MB, 1)
    Add-Line "Memory:       $freeRamGb GB free of $totalRamGb GB"
} catch {
    Add-Line "Could not query operating system: $($_.Exception.Message)"
}

Add-Section "Processor"
try {
    Get-CimInstance Win32_Processor -ErrorAction Stop | ForEach-Object {
        Add-Line "CPU: $($_.Name.Trim())"
        Add-Line "Cores: $($_.NumberOfCores) physical / $($_.NumberOfLogicalProcessors) logical"
    }
} catch {
    Add-Line "Could not query processor: $($_.Exception.Message)"
}

Add-Section "Disks"
try {
    Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" -ErrorAction Stop | ForEach-Object {
        $sizeGb = [math]::Round($_.Size / 1GB, 1)
        $freeGb = [math]::Round($_.FreeSpace / 1GB, 1)
        $freePct = if ($_.Size -gt 0) { [math]::Round(100 * $_.FreeSpace / $_.Size, 1) } else { 0 }
        $flag = if ($freePct -lt 10) { "  <-- LOW SPACE" } else { "" }
        Add-Line ("{0} {1} GB free of {2} GB ({3}% free){4}" -f $_.DeviceID, $freeGb, $sizeGb, $freePct, $flag)
    }
} catch {
    Add-Line "Could not query disks: $($_.Exception.Message)"
}

Add-Section "Top processes by memory"
try {
    Get-Process -ErrorAction Stop |
        Sort-Object WorkingSet64 -Descending |
        Select-Object -First 8 |
        ForEach-Object {
            Add-Line ("{0,-28} {1,8} MB" -f $_.ProcessName, [math]::Round($_.WorkingSet64 / 1MB))
        }
} catch {
    Add-Line "Could not list processes: $($_.Exception.Message)"
}

Add-Section "Pending reboot indicators"
$pending = @()
if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending") { $pending += "Component Based Servicing" }
if (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired") { $pending += "Windows Update" }
if ($pending.Count -gt 0) {
    Add-Line "Reboot pending: $($pending -join ', ')"
} else {
    Add-Line "No pending reboot indicators found."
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
