# Validation

What was actually checked locally before packaging, and what was not. This lab is **designed, documented, and validated locally — not deployed**. No Azure subscription, tenant, or live system was touched.

## Checks performed

| Check | Method | Result |
|---|---|---|
| File inventory | `find . -type f` | 22 files, matching the README repository layout exactly (including `.gitignore`) |
| JSON parsing | Python `json.load` on `data/service-catalogue.json` and `infra/main.parameters.example.json` | Both parse cleanly |
| SVG well-formedness | Python `xml.etree.ElementTree.parse` on `assets/architecture.svg` | Well-formed XML |
| Relative Markdown links | Scripted scan of every `*.md` link target | All relative links resolve |
| Secrets / real names | Grep for credential patterns, private-key markers, and real employer/hotel names | No hits |
| Production addresses | Grep for IPv4 literals | Only fictional lab addressing (`10.40.0.0/16`, clearly labelled example) and JSON schema/version strings |
| Bicep compilation | Standalone Bicep CLI 0.50.24, `bicep build infra/main.bicep` | **Compiled successfully, exit 0, no warnings** after fixing one storage-name length warning (BCP335) by capping `namePrefix` at 9 characters |
| Compiled resource set | Inspected compiled ARM JSON | Log Analytics workspace, action group, Recovery Services vault, VM backup policy, storage account, diagnostic settings — 6 resources, as designed |
| PowerShell syntax | `pwsh` is **not available** in the build environment, so scripts could not be parsed by PowerShell itself | Careful static review instead: balanced braces/parentheses, `CmdletBinding`/`param` blocks, mandatory parameters, confirmation guards, no credentials, read-only scripts contain no mutating cmdlets. **Syntax must be re-checked with `pwsh` before any approved deployment** |
| Zip integrity | Zip created from the package directory and contents listed | Contents match the 22-file inventory, no stray files |

## What compilation does and does not prove

Bicep compilation proves the template is syntactically valid and schema-consistent with the API versions used. It does **not** prove deployment would succeed in a given subscription (quota, policy, naming collisions, and regional availability are deployment-time concerns), and it does not prove backup/restore behaviour. Those require a separately approved deployment and restore test — see [restore-test-plan.md](restore-test-plan.md).

## Explicitly not done

- No Azure deployment, no `WhatIf` against a subscription, no tenant access.
- No GitHub publication, no LinkedIn post or Project entry.
- No live backup, restore, failover, or alert test.
- No vendor (PMS/POS/door-lock/payment) validation; vendor procedures are referenced as dependencies, not reproduced.

## Next-stage options (each needs separate approval)

1. Review the design and adjust tiers/thresholds/retention.
2. Publish to GitHub and add as a LinkedIn Project with designed/documented wording.
3. Deploy a small slice in a lab subscription, parse scripts with `pwsh`, run one real backup + isolated restore, and file the evidence template for real.
