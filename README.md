# IT Support Toolkit

Read-only diagnostic scripts for Level 1–2 IT support on Windows, Linux and macOS, by [Jaime Ivan Rodríguez Morales (Ivan Tech Coach)](https://ivantechcoach.com) — IT Support Specialist (N1–N2) with 20+ years in technical support, infrastructure, networking and cybersecurity.

Every script in this repository is **read-only**: it collects information and prints a report. Nothing is installed, changed, deleted or sent anywhere, and no administrator rights are required. Reports can optionally be saved to a local text file to attach to a support ticket.

## Scripts

| Script | Platform | What it reports |
| --- | --- | --- |
| [`powershell/Get-SystemHealth.ps1`](powershell/Get-SystemHealth.ps1) | Windows | OS and build, uptime, CPU, RAM, disk space per drive, top processes by memory, pending reboot indicators |
| [`powershell/Test-NetworkDiagnostics.ps1`](powershell/Test-NetworkDiagnostics.ps1) | Windows | IP configuration, default gateway reachability, DNS resolution, HTTPS connectivity |
| [`bash/system-health.sh`](bash/system-health.sh) | Linux / macOS | OS and kernel, uptime, load, memory, disk space, top processes by memory |
| [`bash/network-diagnostics.sh`](bash/network-diagnostics.sh) | Linux / macOS | IP configuration, default gateway reachability, DNS resolution, HTTPS connectivity |

## Usage

Windows (PowerShell):

```powershell
# System health report
.\powershell\Get-SystemHealth.ps1

# Network diagnostics, saving the report for a ticket
.\powershell\Test-NetworkDiagnostics.ps1 -OutputPath .\reports\network.txt

# Test a specific host
.\powershell\Test-NetworkDiagnostics.ps1 -TargetHost ivantechcoach.com
```

Linux / macOS (Bash):

```bash
chmod +x bash/*.sh

# System health report
./bash/system-health.sh

# Network diagnostics, saving the report for a ticket
./bash/network-diagnostics.sh --output reports/network.txt

# Test a specific host
./bash/network-diagnostics.sh --target ivantechcoach.com
```

## Support workflow

The scripts follow the triage order I use in day-to-day support — see [`docs/triage-runbook.md`](docs/triage-runbook.md):

1. Capture the baseline (system health) before changing anything.
2. Isolate the layer: device, local network, DNS, or internet service.
3. Attach the report to the ticket so the next technician starts from evidence, not guesses.

## Safety

- Read-only by design: no configuration changes, no cleanup, no remote calls except the optional ping/DNS/HTTPS checks in the network scripts.
- No telemetry and no data leaves the machine; reports are written only where you ask with `-OutputPath` / `--output`.
- Review any script before running it on a production system, as with all support tooling.

## Roadmap

- Printer and peripheral diagnostics
- Microsoft 365 / OneDrive sync status checks
- Log collection bundle for ticket escalation (with explicit consent and redaction)

## License

MIT — see [LICENSE](LICENSE).
