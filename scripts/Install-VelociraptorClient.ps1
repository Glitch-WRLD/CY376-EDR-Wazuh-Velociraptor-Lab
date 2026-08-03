<#
.SYNOPSIS
    Installs and enrolls the Velociraptor client on the Windows 11 endpoint.
.DESCRIPTION
    Part of the CY376 Blue Team EDR Lab (Wazuh + Velociraptor).
    Downloads the Velociraptor Windows binary and installs it as a service using the
    client configuration exported from the lab's Velociraptor server
    (configs/velociraptor/client.config.yaml — generated during server setup, not
    committed to git since it contains the server's enrollment CA).
    Must be run in an elevated (Administrator) PowerShell session.
.PARAMETER ClientConfigPath
    Path to the client.config.yaml exported from the Velociraptor server GUI/CLI.
#>

#Requires -RunAsAdministrator

param(
    [Parameter(Mandatory = $true)]
    [string]$ClientConfigPath,

    [string]$VelociraptorVersion = "0.77.1",
    [string]$DownloadUrl = "https://github.com/Velocidex/velociraptor/releases/download/v$VelociraptorVersion/velociraptor-v$VelociraptorVersion-windows-amd64.exe"
)

$ErrorActionPreference = "Stop"

$workDir = "C:\EDR_Lab\Velociraptor"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

if (-not (Test-Path $ClientConfigPath)) {
    throw "Client config not found at $ClientConfigPath. Export it from the Velociraptor server first (see report Implementation section)."
}

$exePath    = Join-Path $workDir "velociraptor.exe"
$configDest = Join-Path $workDir "client.config.yaml"

Write-Host "[*] Downloading Velociraptor client binary..."
Invoke-WebRequest -Uri $DownloadUrl -OutFile $exePath -UseBasicParsing

Copy-Item -Path $ClientConfigPath -Destination $configDest -Force

Write-Host "[*] Installing Velociraptor as a Windows service..."
& $exePath --config $configDest service install

Start-Sleep -Seconds 3
Write-Host "[+] Velociraptor client installation complete. Service state:"
Get-Service -Name Velociraptor | Format-Table -AutoSize
