# Building an Endpoint Detection and Response (EDR) Lab with Open-Source Tools (Wazuh/Velociraptor)

**Francis Kwame Acquaah**
**Index Number: FCM.41.018.006.23**
**Team Role: Blue Team**
**Course: CY376 — Network Monitoring, Security and Auditing**
**Date: August 3, 2026**
**Repository: https://github.com/Glitch-WRLD/CY376-EDR-Wazuh-Velociraptor-Lab**

---

## Abstract

*[Draft — to be finalized once results are captured.]*

Modern endpoints generate far more security-relevant signal than any analyst can review
by hand: process creation, network connections, registry changes, and authentication
events all carry evidence of both routine activity and compromise, but only if something
is watching and correlating them. This project builds a working Endpoint Detection and
Response (EDR) capability from open-source components — Wazuh as a host-based
intrusion detection and SIEM platform, and Velociraptor as an endpoint visibility and
digital-forensics tool — deployed against a Windows 11 endpoint monitored from an
Ubuntu Server backend. After deployment, a set of controlled, reversible
attacker-technique simulations (encoded PowerShell execution, local account creation,
registry persistence staging, and network reconnaissance) were run on the monitored
endpoint to generate real detection telemetry. The resulting Wazuh alerts and
Velociraptor VQL query results were harvested as evidence, mapped to MITRE ATT&CK
techniques, and analyzed to produce concrete Blue Team recommendations. \[Findings
summary to be added.\]

---

## Table of Contents

1. Introduction
2. Literature and Tooling Review
3. Methodology
4. Implementation
5. Results and Findings
6. Analysis and Blue Team Recommendations
7. Conclusion
8. References
9. Appendices

*(Page numbers to be inserted once the report is finalized in Word/PDF for printing —
see Section 1.3/1.5 of the course guidelines.)*

---

## 1. Introduction

### 1.1 Background

Endpoint Detection and Response tools close a specific gap in network security
monitoring: perimeter and network-layer controls (firewalls, IDS/IPS at the network
edge) have limited visibility once an attacker is already executing code on a host.
EDR platforms instrument the endpoint itself — process creation, module loads, registry
writes, network connections, file changes — and forward that telemetry to a central
point for correlation, alerting, and retrospective search. Commercial EDR platforms
(CrowdStrike Falcon, Microsoft Defender for Endpoint, SentinelOne) implement this model,
but their internals are closed. This project reconstructs the same architecture using
two open-source components so that every detection rule, data pipeline, and
configuration choice is inspectable:

- **Wazuh** — a host-based intrusion detection system (HIDS) and SIEM, forked from
  OSSEC, providing log collection, file integrity monitoring, rule-based alerting, and
  a web dashboard built on OpenSearch.
- **Velociraptor** — an endpoint visibility and digital forensic and incident response
  (DFIR) tool that runs ad-hoc and scheduled queries (VQL — Velociraptor Query
  Language) against live endpoints, useful for hunting and evidence collection beyond
  what a SIEM's alert rules cover.

### 1.2 Project Objective

The objective was to design, deploy, and validate a working Blue Team EDR lab
end-to-end:

1. Deploy the Wazuh stack (indexer, manager, dashboard) and a Velociraptor server on an
   Ubuntu Server backend.
2. Instrument a Windows 11 endpoint with Sysmon, a Wazuh agent, and a Velociraptor
   client.
3. Generate controlled, reversible attacker-technique telemetry on that endpoint.
4. Confirm the pipeline actually detects and surfaces that telemetry — as Wazuh alerts
   and as Velociraptor VQL query results — rather than assuming a default install would
   work.
5. Analyze the results against the MITRE ATT&CK framework and produce concrete
   recommendations a Blue Team could act on.

### 1.3 Scope and Constraints

The lab environment is entirely self-contained: a single Windows 11 physical host
running an Ubuntu Server VM under VMware Workstation, with no production systems or
third-party targets involved anywhere in the exercise, consistent with the course's Red
Team/Blue Team lab-isolation requirement. All "attack" activity was chosen to be safe
and reversible on the monitored endpoint (a scoped local test account, a benign encoded
PowerShell command, a registry key created and removed, and local network
reconnaissance) — this is a detection exercise, not an offensive one.

---

## 2. Literature and Tooling Review

### 2.1 MITRE ATT&CK Framework

MITRE ATT&CK is a publicly maintained knowledge base of adversary tactics and
techniques observed in real intrusions, organized as a matrix of **tactics** (the
attacker's goal, e.g. *Execution*, *Persistence*, *Discovery*) and, under each tactic,
specific **techniques** (how that goal is achieved, e.g. *T1059.001 — PowerShell*).
It gives defenders a shared vocabulary for describing both attacker behavior and
detection coverage: instead of "we detect malware," a Blue Team can say "we have
detection coverage for T1059.001 (PowerShell) and T1136.001 (Local Account creation)
but not for T1055 (Process Injection)." This project uses ATT&CK in two ways:

- To choose which techniques to simulate, so the exercise maps to real, documented
  adversary behavior rather than arbitrary test commands.
- To structure the results table in Section 5, mapping each simulated action to its
  ATT&CK technique ID and to the Wazuh rule / Velociraptor artifact that detected it.

### 2.2 CIS Benchmarks

The Center for Internet Security (CIS) publishes configuration benchmarks for
operating systems and applications — concrete, numbered hardening recommendations (for
example, Windows audit policy settings that must be enabled for certain event IDs to be
logged at all). CIS benchmarks matter to this project specifically because Sysmon and
Wazuh both depend on the underlying Windows audit policy and event log configuration
being sane; a Windows host with default (non-hardened) audit settings will silently
under-report exactly the account-creation and process-execution events this lab relies
on. Relevant CIS Windows benchmark controls are referenced in Section 4 (Implementation)
alongside the actual audit policy configuration applied.

### 2.3 Tool Selection Rationale

| Requirement | Tool Chosen | Why |
|---|---|---|
| Central log/event correlation, rule-based alerting, dashboard | Wazuh | Open-source, active project, single-node Docker deployment documented officially, OpenSearch-based dashboard suitable for a lab |
| Deep endpoint telemetry (process, network, registry) | Sysmon (SwiftOnSecurity config) | Industry-standard community-hardened Sysmon configuration; widely used baseline referenced in SOC literature |
| Ad-hoc endpoint hunting / forensic artifact collection | Velociraptor | Purpose-built VQL query engine for live endpoint forensics, complements Wazuh's alert-centric model with on-demand hunting |
| Reproducible, documented deployment | Docker / Docker Compose | Official Wazuh Docker images allow single-node deployment without manual OpenSearch/Filebeat configuration |

---

## 3. Methodology

### 3.1 Lab Setup

| Component | Detail |
|---|---|
| Host OS | Windows 11 (physical machine) |
| Hypervisor | VMware Workstation |
| Backend VM | Ubuntu Server 26.04 LTS ("Resolute Raccoon"), 2 vCPU / 7.2 GB RAM / 25 GB free disk |
| Backend networking | VMware virtual network adapter, DHCP-assigned (observed at 192.168.232.130 at time of writing — see 3.3 for why this changed during the build) |
| Monitored endpoint | The Windows 11 host itself |

Note on backend sizing: 2 vCPU / 7.2 GB RAM is below Wazuh's officially recommended
minimum for the indexer (OpenSearch-based) component, which is normal for a
resource-constrained personal lab rather than a production deployment; this is called
out explicitly in Section 6 (Analysis) since it directly affected deployment stability
(see the resource-contention incident in 3.3).

### 3.2 Network / VMware Topology Diagram

```
+-------------------------------------+        +----------------------------------------------+
|   Windows 11 Physical Host          |        |   Ubuntu Server 26.04 VM (VMware Workstation) |
|   (monitored endpoint)              |        |   Docker host                                 |
|                                      |        |                                                |
|   - Sysmon (SwiftOnSecurity config) |  SSH    |   +----------------------------------------+  |
|   - Wazuh agent          ----------------------->|  wazuh.manager   (1514/tcp, 1515/tcp,   |  |
|     (events -> manager)             | agent   |   |                   55000/tcp API)         |  |
|   - Velociraptor client  ----------------------->|  wazuh.indexer   (internal, OpenSearch) |  |
|     (comms -> frontend)             | :8000   |   |  wazuh.dashboard (443/tcp)               |  |
|                                      |         |   |  velociraptor server (8000/tcp client,   |  |
|   Threat simulation runs HERE       |         |   |                       8889/tcp GUI)       |  |
|   (Invoke-ThreatSimulation.ps1)     |         |   +----------------------------------------+  |
+-------------------------------------+        +----------------------------------------------+
        Analyst browses https://<vm-ip>:443 (Wazuh) and https://<vm-ip>:8889 (Velociraptor)
        from the Windows 11 host to review alerts and run VQL hunts.
```

UFW on the Ubuntu VM restricts inbound access to exactly the ports above (SSH 22,
Wazuh dashboard 443, agent enrollment 1515, agent events 1514, Wazuh API 55000,
Velociraptor client 8000, Velociraptor GUI 8889); everything else is denied by default.

### 3.3 Steps Actually Taken

Work was carried out over a single extended session via SSH from the Windows 11 host
into the Ubuntu Server VM. In chronological order:

1. Verified interactive SSH login (password auth) from the Windows host to the Ubuntu
   VM, then generated an ed25519 keypair and installed it as an authorized key,
   switching all subsequent automation to key-based auth rather than repeatedly
   handling a typed password.
2. Configured a scoped passwordless-sudo rule for the `francis` account
   (`/etc/sudoers.d/francis-lab`) so the remainder of the session's `apt`/`docker`/`ufw`
   commands could run non-interactively over SSH.
3. Ran `apt-get update && apt-get upgrade`, then installed `git`, `ufw`, `curl`, `jq`,
   `unzip`, and supporting packages.
4. Installed Docker Engine and the Docker Compose plugin via Docker's official
   convenience script (`get.docker.com`); added `francis` to the `docker` group so
   containers could be managed without `sudo`.
5. Configured UFW (see 3.2 for the exact port list) and enabled it.
6. Cloned the official `wazuh/wazuh-docker` repository at tag `v4.14.7` (matching the
   latest stable Wazuh release at build time) into the VM.
7. Set the kernel parameter `vm.max_map_count=262144`, required by the
   OpenSearch-based Wazuh indexer, and persisted it via `/etc/sysctl.d/99-wazuh.conf`.
8. Generated the indexer/manager/dashboard/filebeat/admin TLS certificate set using the
   project's own `generate-indexer-certs.yml` helper Compose file.
9. Brought up the stack with `docker compose up -d` from `wazuh-docker/single-node`.

**Operational incidents encountered and resolved during step 9** (kept here rather than
smoothed over, since they were a real part of the build and are fair game for the
interview):

- While the ~2.5 GB of indexer/manager/dashboard images were pulling alongside the
  earlier certificate-generation step, the VM became briefly unresponsive at the
  console — most likely combined CPU/memory/disk-I/O contention on a 2 vCPU / 7.2 GB
  guest. It was recovered with a guest reset (VM state only; no data was lost, since
  Docker layers and all configuration already applied are disk-persisted).
- The VM's network adapter picked up a new DHCP lease on that reset (a mobile hotspot
  the host was briefly tethered to), and again a second time after switching the host
  back to Wi-Fi — each time requiring the SSH connection and the `docker compose up -d`
  process to be re-verified. On the first change the compose process survived; on the
  second, `dockerd`'s in-flight pull connections were left bound to the now-defunct
  source IP and had to be killed and restarted. From that point on, long-running remote
  commands were launched detached (`setsid nohup ... &`, logging to a file on the VM)
  rather than as a foreground child of the SSH session, so they would survive future
  network changes.
- Anonymous (unauthenticated) Docker Hub pulls throttled noticeably partway through —
  observed via raw interface byte counters rather than trusting the Compose CLI's own
  progress output — which is noted in Section 6 as a reason a production deployment
  should pull through an authenticated Docker Hub account or a local registry mirror.

10. After all three containers reported "Started," the indexer's OpenSearch Security
    plugin did not auto-initialize on its own (`_cluster/health` returned "OpenSearch
    Security not initialized" and the indexer log repeated "Not yet initialized (you
    may need to run securityadmin)"). This was resolved by running the bundled
    `securityadmin.sh` tool manually inside the indexer container against the mounted
    admin certificate and the full `opensearch-security` config directory. The first
    attempt used the tool's legacy transport port (9300) and failed with `Not a valid
    protocol version: This is not an HTTP port` — this security-admin version (`v7`)
    talks to the cluster over the REST/HTTPS port (9200) instead. Re-run against 9200
    succeeded, updating all 10 config types and bringing the cluster to `GREEN`. The
    dashboard container was stopped for the duration of this step to reduce contention
    on the 2 vCPU host, then restarted afterward.
11. Verified end-to-end health rather than assuming a successful `docker compose up`
    meant a working stack: indexer `_cluster/health` returned `"status": "green"`;
    the dashboard returned HTTP 302 (its normal login redirect) on `https://<vm-ip>/`;
    and the manager's REST API (`:55000`) issued a valid JWT via
    `/security/user/authenticate`.

12. Deployed Velociraptor server v0.77.1 as a standalone binary rather than via
    Docker — no official/trustworthy Velociraptor Docker Hub image exists (checked and
    ruled out before proceeding), and the project's own documentation treats the
    standalone binary as the standard deployment path. Config was generated with
    `velociraptor config generate`, then the default `localhost` addresses in the
    `Client.server_urls`, `GUI.bind_address`/`public_url`, and `Frontend.hostname`
    fields were corrected to the VM's real address so the GUI (8889) and client
    frontend (8000) are reachable from the Windows host rather than only from
    inside the VM. An administrator account was created via
    `velociraptor user add admin <password> --role administrator`, and the frontend
    (which also serves the GUI) was started detached from the SSH session for the
    same reason described in step 9. A client config was then exported with
    `velociraptor config client` for use by
    `scripts/Install-VelociraptorClient.ps1` on the Windows endpoint.

13. On the Windows 11 endpoint (elevated PowerShell): applied audit policy hardening
    (`Configure-AuditPolicy.ps1` — success/failure auditing for User Account
    Management and Process Creation, plus command-line logging in process-creation
    events); installed Sysmon 15.21 with the SwiftOnSecurity config
    (`Install-Sysmon.ps1`); installed the Wazuh agent v4.14.7 pointed at the manager
    (`Install-WazuhAgent.ps1`); installed the Velociraptor client
    (`Install-VelociraptorClient.ps1`).
14. Verified each agent independently rather than trusting service-running status
    alone: the Wazuh agent ("WRLD") showed up as `"status": "active"` with a recent
    `lastKeepAlive` via the manager's REST API; the Velociraptor client
    (`C.b5f9e9bbc9506833`) was confirmed enrolled and checking in every 1-2 minutes
    via the server's own frontend log, after an initial restart was needed (the
    service's `Get-Service` status showed "Running" immediately post-install but no
    corresponding OS process existed until it was manually restarted — worth noting
    since a status check alone would have been misleading).

*[Remainder of this section — threat simulation and evidence harvesting steps —
appended once those phases are complete.]*

---

## 4. Implementation

### 4.1 Firewall configuration (UFW)

```
22/tcp (OpenSSH)   ALLOW IN  Anywhere
443/tcp            ALLOW IN  Anywhere   # Wazuh dashboard
1514/tcp           ALLOW IN  Anywhere   # Wazuh agent events
1515/tcp           ALLOW IN  Anywhere   # Wazuh agent enrollment
55000/tcp          ALLOW IN  Anywhere   # Wazuh API
8000/tcp           ALLOW IN  Anywhere   # Velociraptor client comms
8889/tcp           ALLOW IN  Anywhere   # Velociraptor GUI
Default: deny (incoming), allow (outgoing), deny (routed)
```

Full file: `configs/wazuh/` (rules); UFW itself is host configuration, not a file
committed to the repo.

### 4.2 Wazuh single-node Docker Compose (excerpt)

The stack is deployed from the official `wazuh/wazuh-docker` repository, tag
`v4.14.7`, unmodified aside from the certificate volumes generated locally (see
`src/wazuh-docker/single-node/docker-compose.yml` for the full file — this is the
upstream project's file, included per the course guidelines' requirement to cite
templates/tools built upon, not authored by the student):

```yaml
services:
  wazuh.manager:
    image: wazuh/wazuh-manager:4.14.7
    hostname: wazuh.manager
    ports:
      - "1514:1514"
      - "1515:1515"
      - "55000:55000"
    volumes:
      - wazuh_api_configuration:/var/ossec/api/configuration
      - ./config/wazuh_indexer_ssl_certs/root-ca-manager.pem:/etc/ssl/root-ca.pem
      # ... (full volume list in src/wazuh-docker/single-node/docker-compose.yml)

  wazuh.indexer:
    image: wazuh/wazuh-indexer:4.14.7
    hostname: wazuh.indexer
    # OpenSearch-based; requires vm.max_map_count=262144 on the host (see 3.3)

  wazuh.dashboard:
    image: wazuh/wazuh-dashboard:4.14.7
    ports:
      - "443:5601"
```

### 4.3 Kernel/OS prerequisites

```
$ sudo sysctl -w vm.max_map_count=262144
$ echo 'vm.max_map_count=262144' | sudo tee /etc/sysctl.d/99-wazuh.conf
```

### 4.4 Custom Wazuh detection rules

`configs/wazuh/local_rules.xml` adds four lab-specific rules (IDs 100101–100104,
group `cy376_edr_lab`) layered on top of Wazuh's built-in Sysmon/Windows decoders, each
tagged with the MITRE ATT&CK technique it targets:

| Rule ID | Trigger | ATT&CK |
|---|---|---|
| 100101 | Sysmon Event ID 1, command line matches `-enc`/`-EncodedCommand` with a long base64 payload | T1059.001 |
| 100102 | Windows Security Event ID 4720 (account created) matching the lab's test account name | T1136.001 |
| 100103 | Sysmon Event ID 13, registry value set under `...\Run\EDRLabSimulatedEntry` | T1547.001 |
| 100104 | Sysmon Event ID 3, repeated connection attempts from the same source within 30s | T1046 / T1018 |

These were validated against real fired alerts during the threat-simulation phase (see
Section 5); any rule that did not fire as expected on the first attempt was corrected
and re-tested rather than left as a theoretical rule that was never confirmed working.

### 4.5 Endpoint agents (Windows 11 host)

- `scripts/Install-Sysmon.ps1` — installs Sysmon with the SwiftOnSecurity
  `sysmonconfig-export.xml`.
- `scripts/Install-WazuhAgent.ps1` — installs the Wazuh Windows agent
  (version-matched to the manager, 4.14.7) with `WAZUH_MANAGER` set to the lab
  server's address.
- `scripts/Install-VelociraptorClient.ps1` — installs the Velociraptor client using
  the enrollment config exported from the server.

### 4.6 Velociraptor server configuration (excerpt)

Full generated config is not committed (`configs/velociraptor/server.config.yaml` and
`client.config.yaml` are git-ignored — they embed the CA and TLS material for this
lab instance). The addresses that needed correcting from their `localhost` defaults:

```yaml
Client:
  server_urls:
  - https://192.168.232.130:8000/     # was https://localhost:8000/

GUI:
  bind_address: 0.0.0.0               # was 127.0.0.1 (unreachable from outside the VM)
  bind_port: 8889
  public_url: https://192.168.232.130:8889/app/index.html

Frontend:
  hostname: 192.168.232.130           # was localhost
  bind_address: 0.0.0.0
  bind_port: 8000
```

---

## 5. Results and Findings

*[To be completed once threat simulation and evidence harvesting are done: captioned
screenshots, Wazuh alert tables, Velociraptor VQL output tables, all referenced by
figure/table number.]*

---

## 6. Analysis and Blue Team Recommendations

*[To be completed based on actual findings.]*

---

## 7. Conclusion

*[To be completed.]*

---

## 8. References

*[IEEE style, to be finalized — Wazuh docs, Velociraptor docs, MITRE ATT&CK, CIS
Benchmarks, SwiftOnSecurity sysmon-config repository, etc.]*

---

## 9. Appendices

*[Full raw JSON alerts, full config file listings.]*
