# Support triage runbook

The order I follow for Level 1–2 incidents, and the order the scripts in this
repository are designed around. The goal is to isolate the failing layer with
evidence before changing anything.

## 1. Capture the baseline

- What exactly fails, since when, and what changed recently?
- Run the system health script and attach the report to the ticket.
- Check the obvious: power, cables, Wi-Fi association, disk space, pending
  reboot, and whether the problem affects one user, one device, or everyone.

## 2. Isolate the layer (network incidents)

1. **Device** — does it have a valid IP address, gateway and DNS servers?
   A self-assigned 169.254.x.x address means DHCP never answered.
2. **Local network** — is the default gateway reachable? If not, the problem
   is local: cabling, Wi-Fi, switch port, or the router itself.
3. **DNS** — does name resolution work? If IPs respond but names do not,
   check the configured DNS servers before touching anything else.
4. **Internet service** — does HTTPS to a known host respond? If the gateway
   and DNS are fine but HTTPS fails, escalate towards the ISP/router with the
   report attached.

`Test-NetworkDiagnostics.ps1` / `network-diagnostics.sh` run exactly these
four checks in order.

## 3. Fix, verify, document

- Apply the smallest change that addresses the isolated layer.
- Re-run the same script and compare reports; "it works now" is not a
  verification.
- Close the ticket with cause, fix, and the before/after evidence so the
  next technician does not start from zero.

## Escalation

Escalate to Level 3 / vendor when the evidence points outside your control
(ISP outage, hardware failure under warranty, security incident), attaching
the baseline and diagnostic reports and the steps already ruled out.
