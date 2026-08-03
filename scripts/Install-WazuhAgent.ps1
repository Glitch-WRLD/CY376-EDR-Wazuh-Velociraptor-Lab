<#
.SYNOPSIS
    Installs and enrolls the Wazuh Windows agent, pointed at the lab's Wazuh manager.
.DESCRIPTION
    Part of the CY376 Blue Team EDR Lab (Wazuh + Velociraptor).
    Downloads the Wazuh agent MSI (matching the manager's version, 4.14.7) and installs
    it non-interactively with WAZUH_MANAGER set to the Ubuntu Server lab host, then
    starts the agent service.
    Must be run in an elevated (Administrator) PowerShell session.
.PARAMETER ManagerAddress
    IP or hostname of the Wazuh manager. Defaults to the lab's Ubuntu server.
#>

#Requires -RunAsAdministrator

param(
    [string]$ManagerAddress = "192.168.232.130",
    [string]$AgentVersion   = "4.14.7-1"
)

$ErrorActionPreference = "Stop"

$workDir = "C:\EDR_Lab\WazuhAgent"
New-Item -ItemType Directory -Path $workDir -Force | Out-Null

$msiUrl  = "https://packages.wazuh.com/4.x/windows/wazuh-agent-$AgentVersion.msi"
$msiPath = Join-Path $workDir "wazuh-agent.msi"

Write-Host "[*] Downloading Wazuh agent $AgentVersion..."
Invoke-WebRequest -Uri $msiUrl -OutFile $msiPath -UseBasicParsing

Write-Host "[*] Installing Wazuh agent (manager=$ManagerAddress)..."
$msiArgs = @(
    "/i", "`"$msiPath`"",
    "/q",
    "WAZUH_MANAGER=$ManagerAddress",
    "WAZUH_REGISTRATION_SERVER=$ManagerAddress"
)
Start-Process msiexec.exe -ArgumentList $msiArgs -Wait -NoNewWindow

Write-Host "[*] Adding Sysmon eventchannel localfile block to ossec.conf..."
# NOTE: the agent's default ossec.conf only collects Application/Security/System
# channels - NOT Microsoft-Windows-Sysmon/Operational. Without this block, Sysmon
# logs correctly on the endpoint but the resulting events never reach the manager at
# all (see Blue_Team_EDR_Report.md Section 3.3, step 16, for how this was discovered).
$ossecConfPath = "C:\Program Files (x86)\ossec-agent\ossec.conf"
$sysmonBlock = @"
  <localfile>
    <location>Microsoft-Windows-Sysmon/Operational</location>
    <log_format>eventchannel</log_format>
  </localfile>
"@
$ossecConf = Get-Content -Path $ossecConfPath -Raw
if ($ossecConf -notmatch "Microsoft-Windows-Sysmon/Operational") {
    $ossecConf = $ossecConf -replace "</ossec_config>", "$sysmonBlock`r`n</ossec_config>"
    Set-Content -Path $ossecConfPath -Value $ossecConf -NoNewline
    Write-Host "[+] Sysmon localfile block added."
} else {
    Write-Host "[=] Sysmon localfile block already present, skipping."
}

Write-Host "[*] Starting Wazuh agent service..."
Set-Service -Name WazuhSvc -StartupType Automatic
Start-Service -Name WazuhSvc

Start-Sleep -Seconds 5
Write-Host "[+] Wazuh agent installation complete. Service state:"
Get-Service -Name WazuhSvc | Format-Table -AutoSize

Write-Host "[*] Agent config (ossec.conf manager block):"
Select-String -Path "C:\Program Files (x86)\ossec-agent\ossec.conf" -Pattern "<address>|<server>" -Context 0,1
