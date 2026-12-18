# Windows native — phase 1

This branch retains the original deployment entry point. Do not run the legacy BAT for native diagnostics.

From the repository root, in PowerShell:

```powershell
powershell.exe -NoProfile -File .\scripts\diagnose.ps1
```

No administrator rights, downloads, service starts/stops or configuration changes are requested by this script. Edit config/services.json only if your installation paths differ. Null values mean not configured.

The report inventories paths, executable presence, listening sockets, physical RAM, NVIDIA GPU memory (when nvidia-smi is available), and possible NPU devices. Listening sockets do not prove service identity or API health. NPU name matching does not establish inference support. Resource thresholds are advisory; no scheduling is implemented.

## Acceptance checks (pending Windows execution)

- Existing installation: expected paths and listening ports appear.
- Missing service: missing path or unconfigured state is reported without installation.
- Stopped service: no listener is reported.
- Low RAM: advisory flag reflects configured threshold.
- No NVIDIA CLI: diagnostics still return a report.

Next: API health probes, GUI integration, explicit service lifecycle controls, configuration backup, tests and resource arbitration.
