# CY376 Blue Team EDR Lab — Wazuh + Velociraptor

**Student:** Francis Kwame Acquaah
**Index Number:** FCM.41.018.006.23
**Course:** CY376: Network Monitoring, Security and Auditing
**Team Role:** Blue Team
**Date:** August 2026

## Summary

This repository contains the full build of an open-source Endpoint Detection and
Response (EDR) lab, combining **Wazuh** (SIEM/HIDS) and **Velociraptor** (DFIR/endpoint
visibility) to monitor a Windows 11 endpoint from an Ubuntu Server backend. The lab
deploys both stacks, generates real (but lab-contained) attacker-technique telemetry on
the monitored endpoint, and captures the resulting detections and forensic artifacts as
evidence.

Full write-up, methodology, MITRE ATT&CK mapping, and analysis: see
[`docs/Blue_Team_EDR_Report.md`](docs/Blue_Team_EDR_Report.md) (also provided as PDF in
the same folder).

## Lab Topology

| Component | Role | OS |
|---|---|---|
| Windows 11 physical host | Monitored endpoint (Sysmon, Wazuh agent, Velociraptor client) | Windows 11 |
| Ubuntu Server VM (VMware Workstation) | Wazuh manager/indexer/dashboard + Velociraptor server (Docker) | Ubuntu Server 26.04 LTS |

See `docs/Blue_Team_EDR_Report.md` (Methodology section) for the full network diagram.

## Tools Used

- **Wazuh** v4.14.7 (indexer, manager, dashboard) — Docker single-node deployment
- **Velociraptor** — Docker-deployed server + Windows client
- **Sysmon** (SwiftOnSecurity configuration) — endpoint telemetry source
- Docker / Docker Compose, UFW, Git

## Repository Structure

```
├── README.md              This file
├── .gitignore              Excludes secrets, credentials, large dumps
├── src/                     Docker Compose files and container configs
├── configs/                 sysmonconfig.xml, Wazuh local_rules.xml, Velociraptor configs
├── scripts/                 Deployment & telemetry simulation automation
├── evidence/                Harvested alert JSON, VQL query output, screenshots
└── docs/                    Final report (Markdown + PDF + DOCX), presentation
                             deck (PPTX + PDF) and outline
```

## How to Run

1. **Ubuntu server prep:** `scripts/` contains the shell commands used to install
   Docker/UFW and deploy the Wazuh stack from `src/wazuh-docker/single-node/` — see
   the Implementation section of the report for the exact sequence.
2. **Windows endpoint setup** (run as Administrator):
   - `scripts/Install-Sysmon.ps1` — installs Sysmon with the SwiftOnSecurity config.
   - `scripts/Install-WazuhAgent.ps1 -ManagerAddress <manager-ip>` — installs and
     enrolls the Wazuh agent.
   - `scripts/Install-VelociraptorClient.ps1` — installs and enrolls the Velociraptor
     client.
3. **Threat simulation:** `scripts/Invoke-ThreatSimulation.ps1` reproduces the
   controlled, reversible techniques used to generate the evidence in `evidence/`.

## Evidence

Captioned screenshots and raw JSON alert/VQL output are in `evidence/`, referenced by
figure number in the report.

## Academic Integrity Note

This repository was built end-to-end as coursework for CY376. Tooling (Wazuh,
Velociraptor, Sysmon, SwiftOnSecurity config) is third-party open-source software, used
and cited per its own license; deployment scripts, rule configuration, simulation
scripts, and the report were produced by the author for this assignment.
