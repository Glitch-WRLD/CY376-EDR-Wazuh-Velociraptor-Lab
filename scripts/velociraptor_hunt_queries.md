# Velociraptor VQL Queries Used for Evidence Collection

Run from the Velociraptor GUI (or `velociraptor query` CLI) against the enrolled
Windows 11 client, after the threat simulation in `Invoke-ThreatSimulation.ps1`. Output
captured to `evidence/velociraptor/` as JSON.

## 1. Process listing — `Windows.System.Pslist`
Purpose: confirm the encoded PowerShell process (T1059.001) appears in the live
process table with its full command line, and capture parent/child relationships
(`powershell.exe` spawned from whatever launched the simulation script).

```vql
SELECT Name, Pid, Ppid, CommandLine, Username
FROM pslist()
WHERE Name =~ "powershell"
```

## 2. Mutant/mutex detection — `Windows.Detection.Mutants`
Purpose: baseline artifact-hunting query — lists named mutexes held by running
processes, useful for spotting known malware mutex naming patterns even though this
lab's simulated activity is benign. Included to demonstrate the artifact's use as part
of a hunting workflow, not because the benign scripts create anything malicious here.

```vql
SELECT * FROM Artifact.Windows.Detection.Mutants()
```

## 3. Network connections — `Windows.Network.Netstat`
Purpose: capture the state of local network connections during/after the network
reconnaissance simulation (T1046/T1018), to cross-reference against Sysmon Event ID 3
(network connection) telemetry ingested by Wazuh.

```vql
SELECT Pid, Family, Type, Laddr, Raddr, Status, ProcessName
FROM Artifact.Windows.Network.Netstat()
WHERE Status = "ESTAB" OR Status = "LISTEN"
```

## Notes

- Exact artifact names/parameters validated against the Velociraptor version actually
  deployed (see `docs/Blue_Team_EDR_Report.md`, Implementation section, for the
  version and any adjustments needed).
- Raw JSON output for each query is saved under `evidence/velociraptor/` and referenced
  by figure/table number in the report's Results section.
