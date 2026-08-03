# Presentation Outline — CY376 Blue Team EDR Lab
**Francis Kwame Acquaah — FCM.41.018.006.23 — 10 minutes, ~8 slides**

*[Placeholder — final talking points and timings to be filled in once results are
captured. Draft structure below follows the course guidance: one slide on the
objective, one to two on setup, three to five on results with evidence on screen, one
on recommendations, one to close.]*

## Slide 1 — Problem / Objective (~1 min)
- Why EDR matters: network-perimeter tools can't see what happens on the endpoint
  after something is already executing.
- Objective: deploy a working open-source EDR stack (Wazuh + Velociraptor), prove it
  actually detects real attacker techniques, not just that it installs.

## Slide 2 — Lab Setup (~1.5 min)
- Topology: Windows 11 physical host (monitored endpoint) + Ubuntu Server VM (Wazuh +
  Velociraptor backend, Docker).
- Tools: Wazuh 4.14.7 (indexer/manager/dashboard), Velociraptor, Sysmon
  (SwiftOnSecurity config).
- [Diagram from report Section 3.2]

## Slide 3 — Simulated Techniques (MITRE ATT&CK) (~1 min)
- T1059.001 PowerShell (encoded execution)
- T1136.001 Local account creation
- T1547.001 Registry Run-key persistence (staged, reversible)
- T1046/T1018 Network reconnaissance
- All safe/reversible, run only on the lab's own monitored endpoint.

## Slide 4 — Results: Wazuh Detections (~1.5 min)
- [Screenshot: Wazuh dashboard alert list]
- [Screenshot/table: specific rule IDs fired, mapped to ATT&CK technique]

## Slide 5 — Results: Velociraptor Findings (~1.5 min)
- [Screenshot: Windows.System.Pslist / Windows.Detection.Mutants / Windows.Network.Netstat
  VQL query output]
- What Velociraptor surfaced that the SIEM alerts alone didn't.

## Slide 6 — Gaps / What Didn't Get Caught (~1 min)
- Honest account of any technique that wasn't detected cleanly on the first pass, and
  what rule/config change fixed it (or would).

## Slide 7 — Blue Team Recommendations (~1 min)
- 3-4 concrete, prioritized recommendations for a real SOC based on what this lab
  showed (e.g., audit policy hardening, rule tuning, alert-to-ticket workflow).

## Slide 8 — Close (~0.5 min)
- One-sentence recap of what was proven.
- Repo link: https://github.com/Glitch-WRLD/CY376-EDR-Wazuh-Velociraptor-Lab

---
**Interview prep reminder:** be ready to explain, live, every command/script/config in
the repo (per Section 3.2 of the course guidelines) — not just what it does but why
that choice was made over an alternative.
