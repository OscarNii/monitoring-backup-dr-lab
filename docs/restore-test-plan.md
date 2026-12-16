# Restore Test Plan

**A backup is only a hypothesis until a restore is tested.** Job-success emails prove a job ran; only a restore proves data comes back usable, in time, with dependencies intact. Designed/documented only — no test in this plan has been run against a live estate.

## Cadence

| Frequency | Test | Scope | Owner |
|---|---|---|---|
| Monthly | File-level restore | One file/folder from each backup type (VM, file share, MARS, SQL table extract) | IT operations |
| Quarterly | Isolated VM/app restore | Tier 1 app (PMS interface smoke test) + one Tier 0 service into the isolated North Europe landing zone | IT lead |
| Semiannual | Tabletop exercise | Front desk, duty management, IT, finance: walk Scenario 2 or 3 end-to-end on paper | IT lead + duty manager |
| Annual | Full DR exercise | Tier 0→1 recovery incl. manual front-desk fallback and failback, scheduled in low occupancy | IT lead + management |

Restore-test age is itself monitored (M22): monthly test older than 35 days alerts, 45 days escalates to management reporting.

## Rules for every test

1. **Isolated network** — restored systems never join production segments; no route back to the hotel LAN.
2. **Timed** — measure actual restore duration against tier RTO; record data timestamp against RPO.
3. **Validated by the service owner** — IT proves the VM boots; front desk/PMS owner proves check-in works.
4. **Evidence recorded** on [../templates/restore-test-evidence.md](../templates/restore-test-evidence.md), with no guest personal data in the record.
5. **Cleaned up** — test resources deleted/auto-shutdown after evidence capture; restored personal data destroyed.
6. **Lessons loop** — every failure or surprise updates the runbook, catalogue thresholds, or backup policy within 2 weeks.

## Pass / fail criteria

| Criterion | Pass | Fail |
|---|---|---|
| Restore completes | Within tier RTO | Exceeds RTO or errors |
| Data currency | Recovery point within tier RPO | Older than RPO |
| Application validation | Owner smoke test passes (e.g. PMS test check-in, POS posting, key encode) | App unusable despite VM running |
| Dependencies | DNS/AD/interface dependencies identified and working in isolation | Undocumented dependency blocks recovery |
| Evidence | Template complete, timings recorded | Missing/incomplete record |
| Cleanup | Test resources and data removed | Orphaned resources or data remain |

A failed test is a successful test of the *process*: it found the problem on a Tuesday afternoon instead of during a Saturday check-in peak. Failures are reported with the same prominence as passes, with a remediation date and retest.

## What to rotate

- Different recovery points (not always last night's — test the monthly point too).
- Different scenarios (deletion, corruption, region loss via cross-region restore).
- Different operators (the person who wrote the runbook must not be the only person who can execute it).
- Cross-region restore at least annually, since it is the Scenario 7 path.

## Reporting

Quarterly one-page summary to management: tests run, pass/fail, measured RTO/RPO vs target per tier, overdue items, cost of test resources. This turns backup from an IT assertion into management evidence — useful for insurers and auditors as well.
