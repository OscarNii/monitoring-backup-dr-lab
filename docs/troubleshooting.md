# Troubleshooting Companion

Incident decision trees for the alerts in [monitoring-catalogue.md](monitoring-catalogue.md). Designed/documented only. Rule zero: **check power, network, DNS, and time before rebuilding anything** — most infrastructure "mysteries" live there.

## Evidence checklist (capture before fixing)

- [ ] Alert ID, first-seen time, affected tier/service, guest impact Y/N
- [ ] Screenshots/exports of error state (no guest personal data)
- [ ] Recent changes: patching, GPO, firewall, vendor update, certificate renewal
- [ ] Heartbeat/performance graphs for the affected window (Log Analytics)
- [ ] Vendor/provider ticket references
- [ ] Decision log: who declared what, when

## Tree 1 — "PMS is down" (M01/M15)

1. Front desk: manual fallback ready? Duty manager informed?
2. PMS server heartbeat present? No → host/power/network; VM restart path (Scenario 1).
3. Server up, app down → interface/DB services running? DB integrity errors → Scenario 2, vendor engaged, stop interface posting.
4. App up, clients failing → DNS/name resolution, PMS segment firewall, client update mismatch.
5. Only POS/door-lock failing → interface queue (M15/M16/M17): restart interface service per vendor runbook, watch queue drain, reconcile manual postings.

## Tree 2 — Backup job failed / missed (M20/M21)

1. Which item, which error class: agent offline, snapshot failure, vault unreachable, throttling, retention/lock conflict?
2. Agent/heartbeat: is the source server itself healthy (M01)?
3. Network path: VPN/WAN state (M11/M12); on-premises agent bandwidth window.
4. Vault state: soft-delete/immutability events (M25 — treat unexplained delete attempts as Sev 0).
5. Rerun inside the backup window; if two consecutive failures, escalate Sev 1→management: RPO is now at risk, say so plainly.
6. After fix: successful job **plus** file-level restore spot-check before closing.

## Tree 3 — AD / logon problems (M06/M07/M08)

1. One user, one machine, or everyone? Scope first.
2. Time sync on DCs and client (Kerberos tolerance).
3. DNS: client pointing at DCs? SRV records present? Second DC answering?
4. Replication: `repadmin /replsummary` pattern via ingested checks; SYSVOL state.
5. Entra sync: errors or stale (M07); recent bulk account changes?
6. GPO: `gpresult /h` on an affected machine; recent GPO edit without backup export?
7. Only then consider DC rebuild — and pause Entra sync before any authoritative action (Scenario 5).

## Tree 4 — Guest Wi-Fi complaints (M12/M13)

1. Controller up? AP count offline vs baseline? PoE/switch segment?
2. DHCP guest scope utilisation (M09) — full scope looks exactly like "Wi-Fi is down".
3. WAN: ISP failover state, utilisation saturation at check-in peak.
4. Captive portal/DNS path for guests; payment/portal dependencies.
5. Comms: front desk script + expected restore time; log complaint volume for provider/vendor evidence.

## Tree 5 — Phones / SIP trunk down (M14)

1. Internal calls working? (PBX alive, trunk dead) vs all calls dead (PBX/power/PoE).
2. Trunk registration state; provider status page/ticket.
3. Firewall SIP handling after recent rule change; WAN failover changed public IP → trunk re-registration/allowlist.
4. Fallback: front-desk mobile, call-forwarding at provider, guest comms for wake-up calls.

## Tree 6 — Restore is failing during a real incident

1. Stop. State the RTO clock and impact to duty manager before trying variant three.
2. Different recovery point (older, pre-corruption/pre-compromise).
3. Different target (isolated landing zone vs original host).
4. Cross-region restore if the region/vault path is the problem.
5. Vendor escalation with evidence pack; Microsoft support severity raised with business impact stated.
6. Manual fallback extended; management decision point: wait, workaround, or partial service reopening.

## Common traps

- Restoring a VM into production networking "just to check" — duplicate identity/IP, malware re-entry, sync deletion storms.
- Deleting backups/snapshots to free disk during an incident (M04) — destroying the recovery path to fix a symptom.
- Seizing FSMO roles while the old DC might return.
- Treating M365 as backed up because it is "in the cloud" — SaaS availability ≠ your backup.
- Closing an incident when the VM boots, before the service owner validates.
- Alert suppression left on after maintenance — suppression is time-boxed and logged, always.
