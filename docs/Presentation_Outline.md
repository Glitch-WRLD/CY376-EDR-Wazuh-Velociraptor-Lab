# Presentation Outline — CY376 Blue Team EDR Lab
**Francis Kwame Acquaah — FCM.41.018.006.23 — 10 minutes, 8 slides**

Repo: https://github.com/Glitch-WRLD/CY376-EDR-Wazuh-Velociraptor-Lab
Full report: `docs/Blue_Team_EDR_Report.pdf`

## Slide 1 — Problem / Objective (~1 min)
- Network-perimeter tools (firewalls, edge IDS/IPS) have limited visibility once an
  attacker is already executing code on a host — EDR closes that gap.
- Objective: build a working open-source EDR stack (Wazuh + Velociraptor) and *prove*
  it actually detects real attacker techniques end-to-end, not just that it installs.

## Slide 2 — Lab Setup (~1.5 min)
- Topology: Windows 11 physical host (monitored endpoint: Sysmon + Wazuh agent +
  Velociraptor client) + Ubuntu Server 26.04 VM under VMware Workstation (Wazuh
  indexer/manager/dashboard + Velociraptor server, all Docker/UFW-fronted).
- Tools: Wazuh 4.14.7, Velociraptor, Sysmon (SwiftOnSecurity config).
- Diagram: report Section 3.2.

## Slide 3 — Simulated Techniques (MITRE ATT&CK) (~1 min)
- T1059.001 — encoded PowerShell execution
- T1136.001 — local account creation
- T1547.001 — registry Run-key persistence (staged, then removed)
- T1046/T1018 — local network reconnaissance
- All safe, reversible, run only on the lab's own monitored endpoint — a detection
  exercise, not an offensive one.

## Slide 4 — Results: Wazuh Detections (~1.5 min)
- T1059.001 and T1136.001 both confirmed by a built-in rule *and* a custom rule
  (92057/100101 and 60109/100102) — Figure/Table references: report Section 5.2–5.3.
- Getting the custom rules working surfaced 3 real bugs: an unanchored regex, a
  copy-pasted wrong parent rule ID, and a `frequency` rule that crashed
  `wazuh-analysisd` when given the wrong parent tag (report Section 4.4).
- Alert-volume finding: 1,157 process-creation events and 35 level-15 "critical"
  alerts in one session, almost none related to the actual simulations — real,
  measured evidence for alert fatigue (Section 6.1).

## Slide 5 — Results: Velociraptor Findings (~1.5 min)
- `Windows.System.Pslist`, `Windows.Detection.Mutants`, `Windows.Network.Netstat` run
  directly against the endpoint (Section 5.6).
- Netstat independently confirmed the network-recon activity from Slide 3 even where
  Wazuh's own frequency rule did not alert — SIEM alerting and on-demand DFIR hunting
  cover different failure modes of the same visibility problem (Section 6.6).

## Slide 6 — Gaps / What Didn't Get Caught (~1 min)
- T1547.001 (registry Run-key): Sysmon logged it correctly *locally* on the endpoint,
  but it never reached the Wazuh indexer at all — a real, reproducible pipeline gap,
  still open (Section 5.4/6.3).
- Two apparent rule failures (100101, 100102) turned out to be false negatives caused
  by querying Elasticsearch incorrectly, not the rules themselves — caught only by an
  independent cross-check (Section 6.2).
- Bonus, unplanned: a mid-project host restart proved the Velociraptor server's
  detached process doesn't survive a reboot the way the Docker-managed Wazuh stack
  does (Section 5.8/6.5).

## Slide 7 — Blue Team Recommendations (~1 min)
1. Tune/suppress high-volume default rules before they bury the two that matter.
2. Treat a "no alert" result as unverified until cross-checked with an independent
   query.
3. Close the T1547.001 pipeline gap — don't claim registry-persistence coverage until
   it's re-verified end-to-end.
4. Rotate default vendor credentials (`SecretPassword`, `kibanaserver`, etc.) before
   any deployment leaves an isolated lab network.
5. Run Velociraptor (and any DFIR server) as a real `systemd` service, not a detached
   foreground process.

## Slide 8 — Close (~0.5 min)
- Built and validated a working open-source EDR pipeline end-to-end: 2 of 4 techniques
  cleanly detected by two independent rule sources, 1 caught only by DFIR hunting, 1
  honestly reported as an open gap.
- Repo: https://github.com/Glitch-WRLD/CY376-EDR-Wazuh-Velociraptor-Lab

---
**Interview prep reminder:** be ready to explain, live, every command/script/config in
the repo — not just what it does but why that choice was made over an alternative
(e.g., why `if_matched_group` instead of `if_group` for rule 100104; why Velociraptor
was deployed as a standalone binary instead of Docker; why the custom rules overlap
with rules Wazuh already ships built-in).
