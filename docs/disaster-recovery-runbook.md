# Disaster Recovery Runbook

Designed/documented only — not deployed or exercised live. Targets are the tier RTO/RPO from the [README](../README.md). **A backup is only a hypothesis until a restore is tested** — see [restore-test-plan.md](restore-test-plan.md).

## Universal sequence (every scenario)

1. **Detect** — alert (see [monitoring-catalogue.md](monitoring-catalogue.md)), user report, or vendor notice. Start the incident log immediately; timestamps matter for insurance, GDPR/AVG assessment, and lessons learned.
2. **Declare** — duty manager + IT lead decide: incident vs disaster. Declaration criteria per scenario below. Declaring early is cheap; declaring late burns the RTO.
3. **Contain** — stop the damage spreading (isolate segment/host, disable compromised accounts, freeze changes).
4. **Communicate** — front desk first (guest-facing script), then management, then vendors/providers. Guests get honest, minimal information: what is affected, what the workaround is, when the next update comes. No speculation, no personal-data details.
5. **Recover in dependency order** — Tier 0 (network, AD, DNS, DHCP) → Tier 1 (PMS, POS, door locks, payments) → Tier 2 (file/print, voice, Wi-Fi) → Tier 3 (reporting, CCTV review).
6. **Validate before reopening** — service-specific checks below; a green VM is not a working PMS.
7. **Failback** — planned, scheduled, and tested; never improvised at 02:00 because the primary "looks back".
8. **Evidence & lessons** — complete the evidence template, update the runbook, retune alerts.

### Manual front-desk fallback (Tier 1 down)

- Printed, privacy-controlled arrivals/departures and in-house list, generated on a schedule and stored locked; access logged; shredded after use. Guest data on paper is still GDPR/AVG data.
- Manual check-in with ID verification per hotel policy, offline door-key encoding, manual payment procedure agreed with finance, handwritten folio reconciliation when PMS returns.
- Room-status board maintained by housekeeping/front desk until PMS is validated back.

## Scenario 1 — Single VM failure

- **Detection:** M01 heartbeat, host alert. **Declare disaster if:** Tier 1 VM and restart fails, or host loss affects multiple tiers.
- **Contain:** confirm host vs VM; prevent split-brain if the VM restarts elsewhere.
- **Recover:** restart on healthy host; if corrupt, restore latest backup to isolated network, validate, cut over. RTO 1–2h by tier.
- **Validate:** service checks (PMS login + test reservation lookup; POS posting test; door-key encode test).
- **Failback:** live-migrate/restart back in a maintenance window.

## Scenario 2 — PMS database corruption

- **Detection:** PMS errors, M15 queue backlog, vendor alert. **Declare if:** corruption confirmed or DB integrity check fails.
- **Contain:** stop interface services to prevent POS/door-lock posting into a corrupt DB; switch front desk to manual fallback.
- **Recover:** vendor-led DB restore to last known-good point (15-min RPO target); replay/reconcile transactions from POS/manual folios. This is the scenario where backup frequency pays for itself.
- **Validate:** vendor integrity checks, room inventory vs physical board, test check-in/out, interface queues draining.
- **Comms:** management + front desk hourly; guests only if check-in is visibly affected.

## Scenario 3 — Ransomware

- **Detection:** encryption behaviour, ransom note, M25 vault-delete attempt, mass file-change alerts. **Declare immediately** on credible evidence.
- **Contain:** isolate affected segments/hosts (pull network, not power — preserve evidence), disable compromised accounts, protect backups (verify immutability/soft-delete state, suspend delete-capable access via PIM policy), engage insurer/legal/privacy officer; assess GDPR/AVG breach-notification duties with the privacy officer — the clock matters.
- **Recover:** rebuild Tier 0 from known-good media/backups predating compromise, reset credentials broadly (including service accounts), then Tier 1 from immutable recovery points, validating in isolation before reconnecting segments. **Never pay or negotiate without executive/legal direction.**
- **Validate:** malware scan of restored systems, interface tests, monitoring confirms clean heartbeat baseline.
- **Failback:** phased segment reconnection with enhanced monitoring for 2 weeks.

## Scenario 4 — Accidental deletion

- **Detection:** user/vendor report, M25, missing data in app. **Declare if:** Tier 0/1 data or bulk guest/finance data.
- **Contain:** freeze further deletes; identify scope and time window.
- **Recover:** soft-delete recovery first (vault/file-share recycle), then point-in-time restore to isolated target, extract only what was deleted, merge under app-owner supervision.
- **Validate:** record counts, spot checks with data owner; document what could not be recovered and its RPO gap.

## Scenario 5 — Active Directory failure

- **Detection:** M06 replication, logon failures, M08 DNS knock-on. **Declare if:** both DCs unavailable or replication corrupt forest-wide.
- **Contain:** determine single-DC vs forest failure. Single DC: seize/transfer FSMO only per Microsoft guidance and only when the old DC will not return. Forest-wide: stop changes, preserve one DC for recovery.
- **Recover:** rebuild DC from system-state/VM backup in isolation, metadata cleanup, re-establish replication, verify Entra ID sync resumes without mass deletions (sync is a deletion-propagation risk — pause sync until AD is trusted).
- **Validate:** logons, GPO application (`gpresult`), DNS SRV records, DHCP authorisation, time sync, M365 sign-in.
- **Note:** most "AD disasters" are DNS/time problems wearing a costume — check those first ([troubleshooting.md](troubleshooting.md)).

## Scenario 6 — Hotel power / ISP loss

- **Detection:** M27 UPS, M12 WAN, facilities report. **Declare if:** outage >30 min or UPS runtime <15 min.
- **Contain:** graceful shutdown Tier 3→2, preserve Tier 0/1 on UPS/generator; dual-ISP failover for WAN; front desk to manual fallback if PMS unreachable.
- **Recover:** power restoration in reverse order (network → Tier 0 → Tier 1 → Tier 2 → Tier 3), watching for DHCP/DNS race conditions and PMS interface queue storms.
- **Validate:** guest Wi-Fi, payments, phones, door locks, CCTV recording resumed (log the CCTV gap).
- **Comms:** guests proactively for Wi-Fi/lift/lighting impacts via front desk; provider ticket references logged.

## Scenario 7 — Azure region loss (West Europe)

- **Detection:** Azure service health, M01/M11 patterns, vault/monitoring unreachable. **Declare if:** Microsoft confirms regional impact or Tier 1 recovery depends on Azure.
- **Contain:** hotel runs locally; freeze Azure changes; confirm backup data state in North Europe.
- **Recover:** cross-region restore of required VMs/data to North Europe landing zone; repoint monitoring/alerting expectations (heartbeat absence explained, not ignored); VPN re-termination if Azure-hosted services are in the path.
- **Validate:** restored services in isolation, then controlled cutover; data-loss window stated honestly against RPO.
- **Failback:** when West Europe is stable, planned replication/restore back with a maintenance window and fresh restore test — region failback is a project, not a button.

## Azure Site Recovery vs backup restore — the trade-off

| | Backup restore | Azure Site Recovery |
|---|---|---|
| RTO | Hours (restore + validate) | Minutes–1h (failover) |
| RPO | Backup interval | ~5 min replication |
| Cost/complexity | Low; already paying for backup | Per-protected-instance + replica storage/compute; network design, test failovers, runbook discipline |
| Fit | Tier 2/3, most Tier 0 (redundancy first) | Tier 1 PMS app VM **if** management accepts cost for the RTO gain |

Recommendation in this design: backup restore everywhere, ASR only for the PMS application tier, reviewed annually against actual incident data. ASR without test failovers is just expensive hope — same hypothesis rule as backups.

## Communications templates (skeleton)

- **Front desk (internal):** "PMS is down from [time]. Manual check-in in effect. Next update [time]. Escalate guest issues to duty manager."
- **Guests:** "We're experiencing a system issue affecting check-in. We can check you in manually; it may take a few extra minutes. We'll update you by [time]."
- **Management:** impact, tier, RTO clock, data-loss estimate, vendor/provider tickets, decisions needed.
- **Regulator/insurer:** via privacy officer/legal only, on their assessment and wording.
