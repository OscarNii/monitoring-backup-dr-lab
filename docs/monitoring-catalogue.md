# Monitoring Catalogue

Azure Monitor + Log Analytics is the single pane of glass: Azure resources natively, on-premises servers via Azure Arc + Azure Monitor Agent + Data Collection Rules, network/hotel systems via syslog/SNMP/API or ingested health-check output. Workbooks give the front-desk-friendly view (green/amber/red per tier), the engineering view (capacity and error trends), and the evidence view (backup and restore-test freshness).

**Designed/documented only — not deployed.** Thresholds are starting points to tune against a two-week baseline after any real deployment.

## Severity and escalation

| Severity | Meaning | Action group behaviour | Response target (design) |
|---|---|---|---|
| Sev 0 | Tier 0/1 down or guest-impacting now | Page on-call + notify duty manager | Acknowledge 15 min |
| Sev 1 | Tier 1 degraded / Tier 0 redundancy lost | Page on-call in hours, ticket + SMS out of hours | Acknowledge 1 hour |
| Sev 2 | Tier 2 impact or capacity warning | Ticket to IT queue | Next business day |
| Sev 3 | Trend/hygiene (cert expiry >30d, restore test due) | Weekly digest | Planned work |

Escalation: unacknowledged Sev 0/1 re-pages after 15 minutes, then escalates to the IT lead, then duty manager. Every alert links to its first action below and to [troubleshooting.md](troubleshooting.md).

## Anti-fatigue rules

- **Maintenance windows / alert suppression** during planned patching and vendor work; suppression itself is logged and time-boxed.
- **Dynamic thresholds** for CPU/network/Wi-Fi client counts (hotel load is strongly diurnal — check-in peak ≠ 03:00), **static thresholds** for disk-free, certificate expiry, and backup failures where the limit is absolute.
- **Aggregation windows** (e.g. 3 of 5 evaluations) so a single spike does not page anyone.
- **Heartbeat absence is an alert**, not silence: a dead agent and a dead server look identical, and both need a human.
- Monthly alert review: any alert that fired and required no action three times gets retuned or deleted.

## Catalogue

| # | Signal | Threshold / window | Sev | Owner | First action |
|---|---|---|---|---|---|
| M01 | Server heartbeat missing (any Tier 0/1) | No heartbeat 10 min | 0 | On-call | Check host/power/network; confirm agent vs server failure |
| M02 | CPU sustained | >85% for 15 min (dynamic baseline) | 2 (1 if Tier 1) | IT queue | Top process; check PMS interface backlog |
| M03 | Memory pressure | <10% available for 15 min | 2 | IT queue | Leak vs load; plan restart window |
| M04 | Disk free | <15% warning, <8% critical (static) | 2 / 1 | IT queue / on-call | Logs/temp first; never delete backups to free space |
| M05 | Network interface errors/drops | Error rate spike vs baseline | 2 | IT queue | Cable/port/switch check; check guest-Wi-Fi uplink saturation |
| M06 | AD replication failure | Any failure >60 min (`repadmin` via ingested check) | 1 | On-call | DNS/time first, then replication topology |
| M07 | Entra ID sync errors | Sync cycle errors or >3h stale | 1 | On-call | Sync service health; check recent account changes |
| M08 | DNS service / query failures | Service down or failure rate spike | 0/1 | On-call | Second DC answering? Check forwarders and zone health |
| M09 | DHCP service / scope utilisation | Service down (Sev 1); scope >85% (Sev 2) | 1/2 | On-call / queue | Failover partner state; guest scope lease time review |
| M10 | GPO processing errors | Error events on >5 machines/day | 2 | IT queue | `gpresult` on one machine; recent GPO change? |
| M11 | VPN tunnel to Azure down | Down >5 min | 1 | On-call | ISP/firewall; hotel runs locally meanwhile |
| M12 | ISP/WAN failover or both links down | Failover event Sev 2; both down Sev 0 | 2/0 | Queue / on-call | Provider status; front desk informed for guest Wi-Fi |
| M13 | Guest Wi-Fi controller/AP health | Controller down Sev 1; >10% APs offline Sev 2 | 1/2 | On-call / queue | PoE/switch check; guest-impact comms to front desk |
| M14 | PBX / SIP trunk registration lost | Unregistered >5 min | 1 | On-call | Trunk provider, firewall SIP handling, PBX service |
| M15 | PMS interface queue backlog | Queue age >10 min or growing 30 min | 1 | On-call + vendor | Interface service restart per vendor runbook; check POS/door-lock knock-on |
| M16 | POS→PMS posting failures | Any failure batch | 1 | On-call | Revenue risk: confirm manual posting procedure with F&B/front desk |
| M17 | Door-lock interface down | Service down >5 min | 1 | On-call | Offline key procedure at front desk; vendor escalation |
| M18 | Payment terminal path unreachable | Terminals offline >10 min | 1 | On-call | Payment segment/provider path; manual payment fallback per finance policy |
| M19 | Certificate expiry | 30/14/7 days (Sev 3/2/1) | 3→1 | IT queue | Renew; check auto-renewal failure cause |
| M20 | Backup job failure | Any Tier 0/1 job failure | 1 | On-call | [troubleshooting.md](troubleshooting.md) backup tree; rerun window |
| M21 | Backup job missed / no success in 26h | Per protected item | 1 | On-call | Treat as failure until a success is evidenced |
| M22 | Restore test overdue | Monthly test >35 days old | 2→1 at 45d | IT lead | Schedule test; overdue tests are reported to management |
| M23 | CCTV camera/recorder offline | Recorder down Sev 2; >20% cameras Sev 2 | 2 | IT queue | Privacy/security: log gap period for incident records |
| M24 | Break-glass account sign-in | Any use | 0 | IT lead | Verify legitimacy immediately; rotate credential after use |
| M25 | Backup vault delete/modify attempt | Any soft-delete/immutability event | 0 | IT lead | Possible ransomware prep; invoke DR runbook assessment |
| M26 | Log Analytics ingestion anomaly | Daily cap approaching / ingestion drop | 2 | IT queue | Cap trade-off per [cost-and-governance.md](cost-and-governance.md); drop = agent problem |
| M27 | UPS on battery / runtime low | On battery Sev 1; <15 min runtime Sev 0 | 1/0 | On-call + facilities | Graceful shutdown order for Tier 2/3; protect Tier 0/1 |

## Workbooks

1. **Hotel health (duty manager view):** Tier 0–3 RAG, guest Wi-Fi status, PMS/POS/door/payment status, active Sev 0/1 alerts.
2. **Engineering view:** heartbeat grid, CPU/memory/disk trends, AD/DNS/DHCP health, VPN/WAN, interface queues.
3. **Backup & restore evidence:** last successful backup per item, failures, restore-test age per tier, vault soft-delete/immutability state.

Queries backing these views are in [../queries/heartbeat-and-health.kql](../queries/heartbeat-and-health.kql), [../queries/backup-and-restore.kql](../queries/backup-and-restore.kql), and [../queries/identity-and-core-services.kql](../queries/identity-and-core-services.kql).
