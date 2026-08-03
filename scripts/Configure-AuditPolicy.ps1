<#
.SYNOPSIS
    Applies the Windows audit policy settings this lab's detections depend on.
.DESCRIPTION
    Part of the CY376 Blue Team EDR Lab (Wazuh + Velociraptor).
    Sysmon captures process/network/registry events independently of Windows' native
    audit policy, but two of the simulated techniques rely on native Windows Security
    event logging that is NOT enabled by default:
      - T1136.001 (local account creation) needs Event ID 4720, which requires
        "Audit User Account Management" success auditing.
      - Command-line auditing on native process-creation events (4688) is a useful
        cross-check against Sysmon Event ID 1 and is also off by default.
    These map to CIS Microsoft Windows benchmark controls under "Account Management"
    and "Detailed Tracking" audit subcategories. Without this, Wazuh would under-report
    exactly the events this lab is built to demonstrate.
    Must be run in an elevated (Administrator) PowerShell session.
#>

#Requires -RunAsAdministrator

Write-Host "[*] Enabling success auditing for User Account Management (Event ID 4720 etc.)..."
auditpol /set /subcategory:"User Account Management" /success:enable /failure:enable

Write-Host "[*] Enabling success auditing for Process Creation (Event ID 4688)..."
auditpol /set /subcategory:"Process Creation" /success:enable /failure:enable

Write-Host "[*] Enabling command-line logging in process-creation events..."
$regPath = "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Policies\System\Audit"
New-Item -Path $regPath -Force | Out-Null
Set-ItemProperty -Path $regPath -Name "ProcessCreationIncludeCmdLine_Enabled" -Value 1 -Type DWord

Write-Host "[+] Audit policy applied. Current relevant subcategories:"
auditpol /get /subcategory:"User Account Management"
auditpol /get /subcategory:"Process Creation"
