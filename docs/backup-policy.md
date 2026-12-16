# Backup Policy

Designed/documented only — not deployed. Retention figures are design proposals for the fictional hotel; finance/tax and privacy retention must be confirmed with the hotel's finance function and privacy officer before any real use.

## Principle: 3-2-1-1-0

- **3** copies of data (production + 2 backups)
- **2** different media/platforms (on-premises + Azure vault)
- **1** copy off-site (Azure West Europe, geo-replicated to North Europe)
- **1** copy offline/immutable (vault immutability + soft delete; ransomware cannot delete what it cannot reach or modify)
- **0** errors — verified by restore tests, not job-success messages alone

**Snapshots are not backups.** VM/storage snapshots are a short-term operational convenience in the same failure domain; they never count toward the 3-2-1-1-0 copies.

## What is protected, and how

| Workload | Method | Notes |
|---|---|---|
| Azure VMs (Tier 0/1 app servers) | Azure Backup to Recovery Services vault | Daily policy in [../infra/main.bicep](../infra/main.bicep) |
| PMS database | Vendor-supported DB backup/log shipping, copies to vault | 15-min RPO target; vendor agreement required in reality |
| SQL databases | Azure Backup for SQL / native backup to vault | Point-in-time restore where supported |
| Azure file shares | Azure Backup for file shares | Snapshot-based under the hood, vault-managed retention |
| On-premises file servers | MARS agent concept direct to vault | Bandwidth-aware scheduling outside check-in peak |
| AD | System-state backup + VM backup; redundant DCs first | Authoritative restore is a last resort — see runbook |
| Configs (firewall/switch/Wi-Fi/PBX/GPO) | Export on change, versioned, copied off-site | A config you cannot restore is documentation, not backup |
| Microsoft 365 | SaaS data; identity protected via Entra ID | Separate M365 backup product is a management decision, flagged not assumed |
| CCTV | Recorder retention only | Privacy-driven short retention; exports on authorised request only |
| Payment data | **Not backed up by the hotel** | Tokenised/provider-held; keeps PCI scope minimal |

## Vault design

- **Geo-redundant storage (GRS)** with **cross-region restore** enabled: West Europe primary, restorable in North Europe if the region is lost.
- **Soft delete** (14 days in the Bicep design): deleted backup data is recoverable for the retention window; delete operations are alerted (M25).
- **Immutability** enabled in unlocked state in the template, with a documented decision point to lock it once retention is agreed — locking is irreversible for existing recovery points, so it is a governance decision, not a default click.
- **Encryption** at rest by default (platform-managed keys in this design; customer-managed keys are a documented option with key-vault dependency trade-offs).
- **Least-privilege RBAC:** backup operators can run/restore; vault deletion and immutability changes require PIM-elevated, time-bound approval; no standing Owner on the vault for daily accounts.

## Storage redundancy choices (artefacts/reports account)

| Option | Meaning | Fit here |
|---|---|---|
| LRS | 3 copies, one datacentre | Too fragile for DR artefacts |
| ZRS | Zone-redundant in-region | Good for operational data |
| GRS | LRS + async copy to paired region | **Chosen** for backup artefacts/reports: cheap insurance, readable only after failover |
| RA-GRS | GRS + read access to secondary | Only if reports must be readable during a region outage |
| GZRS / RA-GZRS | Zone + geo redundancy | Strongest; justify cost for Tier 1 data if adopted |

The Bicep template uses `Standard_GRS`, public network access disabled, blob public access off, HTTPS only, TLS 1.2 minimum.

## Retention tiers (proposal)

| Tier | Retention | Applies to |
|---|---|---|
| Daily | 14–30 days | All Tier 0–2 backups |
| Weekly | 4–8 weeks | Tier 0/1 |
| Monthly | 12 months | Tier 0/1, finance-adjacent systems |
| Yearly | Per finance/tax advice | Finance records only — **Dutch retention obligations must be confirmed with finance/accountants; this lab does not assert them** |

Longer retention is not automatically better: every extra month of guest personal data is GDPR/AVG exposure. Retention is set per data category with the privacy officer, and expiry is automated by policy, not by someone remembering.

## GDPR/AVG and privacy

- **Data minimisation:** back up systems, not guest data exports; PMS backups contain guest personal data and are encrypted, access-logged, and restore-tested in isolated networks only.
- **CCTV:** short, policy-defined retention; access limited to named roles; any export logged with reason and authoriser. CCTV is not replicated to Azure in this design.
- **Restore-test data:** test restores containing personal data are deleted after evidence capture; evidence records contain no guest data.
- **Data residency:** West/North Europe only in this design.
- **Subject rights:** backup expiry by retention policy is the mechanism; individual erasure from immutable backups is handled by documented process agreed with the privacy officer, not ad-hoc deletion.

## Backup operations

- Jobs scheduled outside check-in/check-out peaks; bandwidth throttling for on-premises agents.
- Failure or missed-job alerts (M20/M21) are Sev 1 — a silent backup failure is a future DR failure.
- Weekly backup report from Log Analytics (see [../queries/backup-and-restore.kql](../queries/backup-and-restore.kql)): success rate, oldest unprotected item, restore-test age.
- Any change to retention, immutability, or vault RBAC is a change-controlled, logged event.
