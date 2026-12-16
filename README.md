# Monitoring, Backup and Disaster Recovery Lab — Fictional Amsterdam Hotel

A hybrid-infrastructure resilience lab by **Emmanuel Oscar Sowah Jnr**, designed around a **fictional 180-room, 4-star hotel in Amsterdam, Netherlands**. It shows how I would monitor, back up, and recover the systems a hotel actually depends on: identity, PMS, POS, door locks, payment connectivity, guest Wi-Fi, voice, and CCTV.

![Monitoring, Backup & Disaster Recovery Lab — fictional Amsterdam hotel](assets/project-cover.png)

![Monitoring, backup and DR architecture](assets/architecture.svg)

> **Status: designed, documented, and validated locally — not deployed.** The Bicep template in this repository was compiled locally (see [docs/validation.md](docs/validation.md) for the exact result), but nothing has been deployed to Azure, no tenant has been touched, and no production or live-testing claim is made. The hotel, its systems, and every example address in this lab are fictional/lab addressing. There are no credentials, tenant IDs, real hotel names, or production data anywhere in this package.

> **Core principle: a backup is only a hypothesis until a restore is tested.**

## Why a hotel?

A hotel is a demanding resilience case in a small footprint. Check-in cannot wait for a restore, door locks and payment terminals must keep working, guest Wi-Fi is a reviewed product feature, and guest data brings GDPR/AVG obligations. At the same time the estate is hybrid: on-premises AD/DNS/DHCP, PMS/POS interfaces, PBX and CCTV, with Azure providing monitoring, backup, and a recovery target. That mix is exactly the Cloud / Infrastructure Engineer & System Administrator work this lab demonstrates.

## The fictional estate

| Layer | Design |
|---|---|
| Hotel network | Segmented VLANs: guest Wi-Fi, staff, PMS/POS, voice/PBX, CCTV, door-lock interface, BMS/management; payment terminals isolated to minimise PCI scope |
| Identity & core services | On-premises Active Directory, DNS, DHCP, Group Policy, synced to Microsoft Entra ID; file/print services |
| Hotel systems | PMS (property management), POS (point of sale), door-lock interface, PBX/SIP trunk, CCTV, BMS |
| Connectivity | Dual ISP concept with automatic failover; site-to-site VPN to Azure |
| Azure primary | West Europe: Log Analytics, Recovery Services vault, backup storage, monitoring workbooks/alerts |
| Azure secondary | North Europe as the paired/DR region: cross-region restore, geo-redundant backup storage |
| Telemetry | Azure Arc + Azure Monitor Agent + Data Collection Rules for on-premises and Azure servers |

Full detail: [docs/architecture.md](docs/architecture.md). Machine-readable model: [data/service-catalogue.json](data/service-catalogue.json).

## Service tiers, RTO and RPO

Recovery order follows dependencies: nothing works without identity and network, and the front desk works before reporting does.

| Tier | Services | RTO | RPO | Recovery approach |
|---|---|---|---|---|
| 0 — Foundation | Network, AD, Entra ID sync, DNS, DHCP | 1 hour | 1 hour | Redundant DCs/DNS/DHCP failover; system-state + VM backup restore |
| 1 — Guest-critical | PMS, POS, door-lock interface, payment connectivity | 2 hours | 15 minutes (PMS DB) / 1 hour (apps) | Frequent DB backup/log shipping concept; Azure Site Recovery candidate for PMS app VM; manual front-desk fallback meanwhile |
| 2 — Operations | File/print, email access (Microsoft 365), voice/PBX | 4 hours | 4 hours | Backup restore; M365 is SaaS — protect access, not the mailbox store |
| 3 — Deferrable | Reporting, archive, CCTV review | 24–72 hours | 24 hours | Restore from backup/archive tier when Tier 0–2 are stable |

RTO = maximum acceptable time to restore service. RPO = maximum acceptable data loss, measured backwards in time. Both are design targets for this fictional hotel, to be agreed with hotel management and system vendors in a real engagement — not guarantees.

## What this lab covers

- **Monitoring** — Azure Monitor, Log Analytics, workbooks, metric/log alerts, action groups and severity-based escalation; heartbeat, CPU/memory/disk/network, AD replication, DNS/DHCP health, GPO, VPN tunnel, ISP/WAN, guest Wi-Fi, PBX/SIP, PMS/POS interface queues, certificate expiry, backup-job failure and overdue restore tests. See [docs/monitoring-catalogue.md](docs/monitoring-catalogue.md).
- **Backup** — 3-2-1-1-0, Recovery Services vault with soft delete and immutability, cross-region restore, VM/SQL/file-share backup, MARS agent concept for on-premises file servers, retention tiers, GDPR/AVG and PCI boundaries. See [docs/backup-policy.md](docs/backup-policy.md).
- **Disaster recovery** — seven scenarios (single VM failure, PMS database corruption, ransomware, accidental deletion, AD failure, hotel power/ISP loss, Azure region loss) with detection, declaration, containment, dependency-ordered recovery, validation, failback, and communications. See [docs/disaster-recovery-runbook.md](docs/disaster-recovery-runbook.md).
- **Restore testing** — monthly file-level, quarterly isolated VM/app, semiannual tabletop, annual DR exercise, with pass/fail criteria and an evidence template. See [docs/restore-test-plan.md](docs/restore-test-plan.md) and [templates/restore-test-evidence.md](templates/restore-test-evidence.md).
- **Troubleshooting** — incident scenarios and decision trees for the failures monitoring will actually surface. See [docs/troubleshooting.md](docs/troubleshooting.md).
- **Cost & governance** — ingestion/retention trade-offs, backup storage tiers, budgets, tagging, Azure Policy concepts. No invented prices. See [docs/cost-and-governance.md](docs/cost-and-governance.md).

## Repository layout

```text
README.md                                  This file
.gitignore                                 Local artefacts, parameters with real values, evidence output
assets/project-cover.png                   Project cover image (1600×900, for GitHub/LinkedIn)
assets/architecture.svg                    Architecture diagram
data/service-catalogue.json                Machine-readable tiers, RTO/RPO, dependencies, backup/monitoring per service
docs/architecture.md                       Hybrid estate design and traffic/telemetry flows
docs/monitoring-catalogue.md               Every alert: signal, threshold, severity, owner, first action
docs/backup-policy.md                      3-2-1-1-0, vault design, retention, GDPR/AVG, PCI boundary
docs/disaster-recovery-runbook.md          Seven DR scenarios, declaration, recovery order, comms, failback
docs/restore-test-plan.md                  Test cadence, pass/fail criteria, evidence loop
docs/troubleshooting.md                    Incident decision trees and evidence checklist
docs/validation.md                         What was actually validated locally, and how
docs/cost-and-governance.md                Cost levers, budgets, tagging, policy — no invented prices
infra/main.bicep                           Log Analytics, action group, Recovery Services vault, VM backup policy, storage, diagnostic settings
infra/main.parameters.example.json         Example parameters (placeholder values only)
queries/heartbeat-and-health.kql           KQL: heartbeat, performance, capacity
queries/backup-and-restore.kql             KQL: backup jobs, failures, restore-test freshness
queries/identity-and-core-services.kql     KQL: AD/DNS/DHCP/GPO health signals
scripts/deploy.ps1                         Guarded deployment (WhatIf + explicit confirmation); not run for this lab
scripts/validate.ps1                       Read-only post-deployment checks (for a future approved deployment)
scripts/health-check.ps1                   Read-only health summary (for a future approved deployment)
scripts/cleanup.ps1                        Strongly guarded lab resource-group removal
templates/restore-test-evidence.md         Fill-in evidence record for every restore test
```

## Deploying (future, separately approved stage)

Nothing in this package has been deployed. If deployment is approved later, the guarded entry point is:

```powershell
./scripts/deploy.ps1 -ResourceGroupName rg-hotelresilience-lab -Location westeurope -AlertEmail you@example.com
```

The script shows the current subscription/account, runs a WhatIf preview first, and requires explicit typed confirmation. `scripts/cleanup.ps1` only targets the named lab resource group and refuses without strong confirmation. `scripts/health-check.ps1` and `scripts/validate.ps1` are read-only.

## Validation status

Validated locally before packaging: JSON parsing, SVG well-formedness, relative Markdown links, a secrets/real-names/production-address grep, Bicep compilation, and a PowerShell syntax/static review. Exact commands and results are recorded in [docs/validation.md](docs/validation.md) — including anything that could not be run, stated plainly.

## Next-stage options (each needs separate approval)

1. **Review first** — walk through the design and adjust tiers, thresholds, or retention.
2. **Publish** — push to GitHub and add as a LinkedIn Project (designed/documented wording).
3. **Deploy a small slice** — e.g. Log Analytics + one alert + one backup policy in a lab subscription, then capture real restore-test evidence.

## Honest scope

Designed and documented by a Cloud / Infrastructure Engineer & System Administrator drawing on Azure (VNets, NSGs, VMs, Storage, Entra ID, Azure Monitor), Active Directory/Microsoft 365, and hotel-networking experience. This lab does not claim Terraform/Bicep or PowerShell/Python production experience, a live Azure deployment, or vendor-specific PMS/POS/door-lock certification. Vendor systems are treated as black boxes with interfaces to monitor and dependencies to respect; in a real hotel their support contracts and recovery procedures would be agreed with each vendor.
