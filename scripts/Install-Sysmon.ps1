<#
.SYNOPSIS
    Installs Sysmon on the Windows 11 endpoint using the SwiftOnSecurity community config.
.DESCRIPTION
    Part of the CY376 Blue Team EDR Lab (Wazuh + Velociraptor).
    Downloads Sysinternals Sysmon and the SwiftOnSecurity sysmonconfig-export.xml,
    then installs Sysmon as a service with that configuration so Wazuh/Velociraptor
    have rich process, network, and registry telemetry to work with.
    Must be run in an elevated (Administrator) PowerShell session.
#>

#Requires -RunAsAdministrator

$ErrorActionPreference = "Stop"

$workDir = "C:\EDR_Lab\Sysmon"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$sysmonZipUrl = "https://download.sysinternals.com/files/Sysmon.zip"
$configUrl    = "https://raw.githubusercontent.com/SwiftOnSecurity/sysmon-config/master/sysmonconfig-export.xml"

$sysmonZip = Join-Path $workDir "Sysmon.zip"
$configXml = Join-Path $workDir "sysmonconfig-export.xml"

Write-Host "[*] Downloading Sysmon..."
Invoke-WebRequest -Uri $sysmonZipUrl -OutFile $sysmonZip -UseBasicParsing

Write-Host "[*] Downloading SwiftOnSecurity Sysmon config..."
Invoke-WebRequest -Uri $configUrl -OutFile $configXml -UseBasicParsing

Write-Host "[*] Extracting Sysmon..."
Expand-Archive -Path $sysmonZip -DestinationPath $workDir -Force

$sysmonExe = Join-Path $workDir "Sysmon64.exe"

if (Get-Service -Name Sysmon64 -ErrorAction SilentlyContinue) {
    Write-Host "[*] Sysmon already installed, updating configuration..."
    & $sysmonExe -c $configXml
} else {
    Write-Host "[*] Installing Sysmon service with SwiftOnSecurity config..."
    & $sysmonExe -accepteula -i $configXml
}

Write-Host "[+] Sysmon installation complete. Verifying service state:"
Get-Service -Name Sysmon64 | Format-Table -AutoSize
