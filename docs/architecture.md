# Architecture — Hybrid Hotel Estate

Fictional 180-room, 4-star hotel in Amsterdam. Designed and documented only; nothing here has been deployed. Example addressing (`10.40.0.0/16`, VLAN IDs in [../data/service-catalogue.json](../data/service-catalogue.json)) is lab/example addressing, not a production blueprint.

![Architecture](../assets/architecture.svg)

## Design goals

1. **Guests never notice infrastructure work** — and when they might, the front desk has a rehearsed manual fallback.
2. **Identity and network first** — every recovery path depends on Tier 0.
3. **Segmentation is a safety control, not just tidiness** — a compromised guest device or CCTV camera must not reach PMS, POS, or payment systems.
4. **Azure for what Azure is good at** — central monitoring, immutable off-site backup, and a recovery region; the hotel keeps running locally if the WAN or Azure is unavailable.
5. **Evidence over assertion** — alerts, backup reports, and restore-test records prove the design works.

## On-premises segments

| Segment | Contains | Key rules |
|---|---|---|
| Guest Wi-Fi | Guest devices, APs | Internet-only, client isolation, captive portal; no route to any internal segment |
| Staff | Back-office workstations | Reaches file/print, M365, PMS client; no direct DB access |
| PMS/POS | PMS/POS servers and terminals | Only defined interface ports in/out; vendor remote access via jump host with MFA and time-bound approval |
| Voice | PBX, handsets | QoS; SIP trunk through firewall; handsets cannot reach staff/PMS segments |
| CCTV | Cameras, recorder | No internet egress except vendor-approved update path; viewing from named staff stations only |
| Door-lock | Lock interface server, encoders | Talks to PMS interface port only; offline key capability at front desk |
| BMS/management | Building systems, switch/AP/firewall management | Admin access from named jump host only |
| Payment | Card terminals | Isolated to minimise PCI scope; outbound to payment provider only; no card data stored or backed up by the hotel |

## Identity and core services (Tier 0)

- Two domain controllers (virtualised on separate hosts where possible) running AD, DNS, and DHCP failover; AD-integrated DNS zones replicate with AD.
- Microsoft Entra ID sync (Entra Connect / Cloud Sync) for Microsoft 365 and Azure access; MFA and Conditional Access protect admin and remote access; break-glass accounts excluded from Conditional Access, vaulted, and alerted on use.
- Group Policy baselines for workstations/servers; GPO changes backed up by export before edit; SYSVOL replication monitored.
- Time synchronisation treated as a Tier 0 dependency: Kerberos, certificates, CCTV evidence, and PMS audit trails all depend on it.

## Azure side

| Component | Region | Purpose |
|---|---|---|
| Log Analytics workspace | West Europe | Single telemetry store for Azure + Arc-enabled on-premises servers |
| Azure Monitor alerts + action groups | West Europe / Global | Severity-based escalation (see [monitoring-catalogue.md](monitoring-catalogue.md)) |
| Recovery Services vault | West Europe, GRS | VM/SQL/file-share backup, soft delete, immutability, cross-region restore |
| Storage account (GRS) | West Europe → North Europe | Backup artefacts/reports; public access disabled, TLS 1.2+, HTTPS only |
| Restore-test landing zone | North Europe | Isolated VNet for quarterly restore tests; no route back to production |
| Azure Site Recovery (candidate) | West → North Europe | Only for Tier 1 VMs where backup-restore RTO is not good enough |

West Europe is primary because the hotel is in the Netherlands (latency, data-residency expectations); North Europe is its paired region and the cross-region restore target. Guest personal data stays in the EU/EEA under this design; any change to that is a GDPR/AVG decision, not an engineering shortcut.

## Telemetry and backup flows

1. **Telemetry:** Azure Monitor Agent on Azure VMs and Arc-enabled on-premises servers, governed by Data Collection Rules (performance counters, Windows Event Logs for AD/DNS/DHCP/GPO, heartbeat). Network devices, Wi-Fi controller, PBX, and PMS/POS interfaces are monitored via syslog/SNMP/API polling into Log Analytics where supported, otherwise via a monitored health-check script whose output is ingested — the catalogue states the signal per alert either way.
2. **Backup:** Azure Backup protects Azure VMs/SQL/file shares; the MARS agent concept protects on-premises file servers directly to the vault; PMS database protection follows the PMS vendor's supported method (frequent DB backup/log shipping) with copies landing in the vault. Config exports (firewall, switches, Wi-Fi controller, PBX, GPO) are versioned and copied off-site on change.
3. **Recovery:** restores land in an isolated network first, are validated, then cut over. Cross-region restore is the path when West Europe itself is the problem.

## Failure domains the design respects

- **WAN/ISP loss:** hotel keeps operating locally (AD, PMS, POS, doors, phones on-premises); guest Wi-Fi and M365 degrade; dual ISP failover is the mitigation, manual front-desk process is the backstop.
- **Single host/VM loss:** redundant Tier 0, VM restart/restore for Tier 1–2.
- **Ransomware:** segmentation slows spread; immutable, soft-delete-protected backups with separate RBAC/PIM-gated delete rights are the recovery path.
- **Azure region loss:** cross-region restore to North Europe; monitoring degrades gracefully (alerts on missing heartbeat are themselves a signal).
- **Hotel power loss:** UPS ride-through for Tier 0/1 network and servers, graceful shutdown order, generator/UPS runtime agreed with facilities; cloud copies unaffected.

## Explicit non-goals

- No cardholder data in hotel backups (PCI scope stays with the payment provider/terminals).
- No indefinite CCTV retention (privacy/AVG — see [backup-policy.md](backup-policy.md)).
- No claim that vendor PMS/POS/door-lock systems are supported in Azure without vendor agreement; the design treats them as interface-monitored black boxes with vendor recovery procedures.
