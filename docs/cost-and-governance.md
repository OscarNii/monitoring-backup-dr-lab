# Cost and Governance

Designed/documented only — not deployed. **No prices are quoted**: Azure pricing changes and depends on agreement/region; this document covers the cost *levers* and the governance that keeps them honest. Any real deployment starts with the Azure pricing calculator and a budget alert, not a number copied from a lab README.

## Cost levers

| Lever | Trade-off | Design choice |
|---|---|---|
| Log Analytics ingestion | More signals = better detection, higher ingestion cost | Collect Tier 0/1 signals fully; sample/trim noisy performance counters; DCRs scoped per server role |
| Log retention | Longer retention = better forensics, higher storage cost | 30 days hot in template; archive tier for security/backup logs per policy; retention per table, not one-size |
| Daily cap | Caps runaway ingestion cost — but **drops data** when hit, blinding monitoring | Cap set as a circuit-breaker with M26 alert at 80%, never as the normal operating mode |
| Backup storage redundancy | GRS costs more than LRS; RA-GRS/GZRS more again | GRS for vault + artefacts; RA-GZRS only if a Tier 1 requirement justifies it |
| Backup retention | Longer/monthly/yearly points cost storage | Tiered retention per [backup-policy.md](backup-policy.md); expiry automated |
| ASR vs backup restore | ASR per-instance + replica cost vs slower restore | ASR only for PMS app tier, reviewed annually |
| Restore-test resources | Isolated VMs/storage during tests | Auto-shutdown + cleanup step in evidence template; test in low-cost hours/sizes |
| Alert action groups | SMS/voice notifications cost per message | Sev 0/1 page, Sev 2 ticket, Sev 3 digest — severity discipline is cost discipline |

## Governance

- **Tagging:** every resource tagged `project`, `environment`, `owner`, `tier`, `cost-centre` (template applies tags; Azure Policy concept: deny untagged resource creation in the lab/production resource groups).
- **Azure Policy concepts:** allowed locations (West/North Europe only — data residency), require soft delete on vaults, deny public network access on storage, require diagnostic settings to Log Analytics, audit VMs without backup.
- **Budgets & alerts:** monthly budget per resource group with 50/80/100% alerts to IT lead + finance; anomaly alert for ingestion spikes.
- **RBAC/PIM:** daily accounts have no standing delete rights on vaults; elevation is just-in-time, approved, and logged. Backup operators ≠ backup deleters.
- **Change control:** retention, immutability lock, alert threshold, and suppression changes are logged changes with a reason; immutability lock is a one-way door and needs management sign-off.
- **Quarterly review:** ingestion by table, backup storage by tier, alert noise (fired-without-action), restore-test evidence, ASR justification. Delete what no longer earns its cost — including alerts.

## What "good" looks like

Management can answer, from evidence: what is protected, when it was last restore-tested, what it costs per tier, and what happens if West Europe, the hotel WAN, or the PMS database fails tonight. If any answer is a shrug, that is the next improvement item.
