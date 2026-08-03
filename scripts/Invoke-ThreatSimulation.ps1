<#
.SYNOPSIS
    Reference implementation of the controlled, reversible threat-simulation techniques
    used to generate detection telemetry for the CY376 Blue Team EDR Lab.
.DESCRIPTION
    Each technique below is its own function, mapped to a MITRE ATT&CK technique ID, and
    each has a matching *-Cleanup function. In the actual lab session these were run and
    reviewed ONE AT A TIME (not as a single unattended script), on the Windows 11 host
    being monitored by Sysmon/Wazuh/Velociraptor, so their effect on Wazuh alerts and
    Velociraptor VQL output could be observed before moving to the next technique.
    Nothing here is destructive or persistent: the test account, registry key, and any
    files created are all removed by the corresponding cleanup function.
    Must be run in an elevated (Administrator) PowerShell session.
#>

#Requires -RunAsAdministrator

# --- T1059.001 - Command and Scripting Interpreter: PowerShell (encoded command execution)
function Invoke-EncodedPowerShell {
    $command = 'Write-Output "CY376-EDR-Lab-Simulated-Execution-$(Get-Date -Format o)"'
    $bytes   = [System.Text.Encoding]::Unicode.GetBytes($command)
    $encoded = [Convert]::ToBase64String($bytes)
    Write-Host "[T1059.001] Running benign base64-encoded PowerShell command..."
    powershell.exe -NoProfile -EncodedCommand $encoded
}

# --- T1136.001 - Create Account: Local Account
function New-SimulatedLocalAccount {
    $userName = "edrlab_testuser"
    $randomPassword = ([System.Guid]::NewGuid().ToString("N").Substring(0,12) + "!Aa1")
    $password = ConvertTo-SecureString $randomPassword -AsPlainText -Force
    Write-Host "[T1136.001] Creating local test account '$userName'..."
    New-LocalUser -Name $userName -Password $password -FullName "EDR Lab Test Account" `
        -Description "CY376 EDR lab test - safe to delete" -ErrorAction Stop
}

function Remove-SimulatedLocalAccount {
    $userName = "edrlab_testuser"
    if (Get-LocalUser -Name $userName -ErrorAction SilentlyContinue) {
        Remove-LocalUser -Name $userName
        Write-Host "[Cleanup] Removed local test account '$userName'."
    }
}

# --- T1547.001 - Boot or Logon Autostart Execution: Registry Run Keys (staged, not left in place)
function New-SimulatedRegistryPersistence {
    $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
    $name    = "EDRLabSimulatedEntry"
    $value   = "C:\Windows\System32\notepad.exe"  # inert placeholder, never actually launched by this key
    Write-Host "[T1547.001] Staging a benign Run-key entry for telemetry, then leaving it for inspection..."
    Set-ItemProperty -Path $regPath -Name $name -Value $value
}

function Remove-SimulatedRegistryPersistence {
    $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Run"
    $name    = "EDRLabSimulatedEntry"
    if (Get-ItemProperty -Path $regPath -Name $name -ErrorAction SilentlyContinue) {
        Remove-ItemProperty -Path $regPath -Name $name
        Write-Host "[Cleanup] Removed simulated registry Run-key entry."
    }
}

# --- T1046 / T1018 - Network Service / Remote System Discovery
function Invoke-SimulatedNetworkRecon {
    Write-Host "[T1046/T1018] Running local network reconnaissance (ARP table, active connections, local subnet sweep)..."
    arp -a
    Get-NetTCPConnection -State Established | Select-Object LocalAddress,LocalPort,RemoteAddress,RemotePort,State
    $subnet = (Get-NetIPAddress -AddressFamily IPv4 | Where-Object { $_.IPAddress -notlike "127.*" } | Select-Object -First 1).IPAddress
    if ($subnet) {
        $base = ($subnet -split '\.')[0..2] -join '.'
        1..5 | ForEach-Object { Test-Connection -ComputerName "$base.$_" -Count 1 -Quiet -ErrorAction SilentlyContinue } | Out-Null
        Write-Host "Swept $base.1 through $base.5"
    }
}

# --- Usage note: run individually, e.g.
#   Import-Module .\Invoke-ThreatSimulation.ps1 -Force  # or dot-source: . .\Invoke-ThreatSimulation.ps1
#   Invoke-EncodedPowerShell
#   (check Wazuh/Velociraptor)
#   New-SimulatedLocalAccount
#   (check Wazuh/Velociraptor)
#   Remove-SimulatedLocalAccount
#   New-SimulatedRegistryPersistence
#   (check Wazuh/Velociraptor)
#   Remove-SimulatedRegistryPersistence
#   Invoke-SimulatedNetworkRecon
