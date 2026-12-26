# Reference model and sources — Azure Security Posture and Exposure

Full version of the Overview → References content, moved out of the workbook in 1.0.16 so the in-workbook panel can stay short. Nothing below is new content: every sentence and link already existed in the workbook's References sub-section before this change. The only addition is the Well-Architected Framework row in the reference model table.

## What it shows

**What it shows** · Official sources and lookup paths to check results at their origin.
**Where to confirm** · Compare the same key and window at the indicated source.
**Limit** · Two screens from the same source are not independent evidence.

**Links and query paths, not integrations.** The domains below organize the references by purpose. The list does not prove ingestion, licensing, permission, coverage or the origin of any result in this panel. Check the same scope at the authoritative source, without changing settings.

## Reference model (Microsoft)

Four references, each with one role. The workbook uses them to **explain** a signal; it does not measure maturity, issue an assessment or replace the source.

**What is measured:** of the four references, only MCSB has data behind it (control states that the queries read from Defender for Cloud). ALZ, Zero Trust and the Well-Architected Framework help organize and explain the reading (where and who; what; how to evaluate the design), but no query measures them directly.

| Microsoft reference | Role in the workbook | How to apply it here | What the workbook cannot verify |
|---|---|---|---|
| [CAF / Azure landing zones (ALZ)](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-areas) | **Where** the control applies and **who** operates it | Separate the **platform landing zone** (central foundation, e.g. connectivity, identity, management) from **workload landing zones**. Design areas: Azure billing and Microsoft Entra tenant · Identity and access management · Resource organization · Network topology and connectivity · Security · Management · Governance · Platform automation and DevOps. | Who actually operates it: the workbook does not read the operating model or RACI. |
| [Zero Trust / Security Adoption Framework (SAF)](https://learn.microsoft.com/en-us/security/zero-trust/implement-overview) | **What** to protect and **why** | Technology pillars: Identity, Endpoints, Applications, Data, Infrastructure, Network and AI; the ALZ table also uses the Visibility, automation, and orchestration pillar. **DevSecOps** and **SecOps** are SAF disciplines, used here only for navigation; they are not technology pillars. | Maturity, licensing and controls outside Azure (user devices; Microsoft 365 beyond file access). |
| [Microsoft cloud security benchmark (MCSB)](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1) | **Which** control is checked | Map a signal to a family or control (MCSB v1 families: NS, IM, PA, DP, AM, LT, IR, PV, ES, BR, DS, GS) **only** where the correspondence is direct, and state what the signal does not cover. MCSB v2, still in preview (checked on 2026-12-24), adds AI (Artificial Intelligence Security) and has no GS family. Control state comes from Defender for Cloud (Governance → Recommendations and benchmark (Defender)). | A compliance score: a partial reading, a sample or missing rows never become a score. |
| [Well-Architected Framework — Security pillar (SE:01–SE:12)](https://learn.microsoft.com/en-us/azure/well-architected/security/) | **How** to evaluate the design against recognized checkpoints, and in what order to read them (foundation before advanced controls) | The Overview's summary boxes are ordered by WAF Security checkpoint (SE:01 baseline → SE:05 identity → SE:06 network → SE:08 hardening → SE:09 secrets → SE:10 monitoring), not an arbitrary tab order. [WAF Security checklist](https://learn.microsoft.com/en-us/azure/well-architected/security/checklist) explicitly states it is aligned with the Zero Trust model. SE:02 (secure development lifecycle) and SE:11 (security testing) are out of scope: they are workload development-process practices, not something a read-only posture review can observe. | A maturity assessment: the workbook does not score WAF maturity levels: see the [maturity model](https://learn.microsoft.com/en-us/azure/well-architected/security/maturity-model) for that. |

**ALZ × Zero Trust.** Microsoft maps the pillars to the design areas in [Incorporate Zero Trust practices in your landing zone](https://learn.microsoft.com/en-us/azure/cloud-adoption-framework/ready/landing-zone/design-area/security-zero-trust): the **Security** area spans all pillars, and many Zero Trust objectives are **outside the landing zone** (per workload or outside Azure).

| Tab | ALZ (where · who) | Zero Trust (what) | MCSB (only if direct) | WAF Security (SE:xx, only if direct) |
|---|---|---|---|---|
| Governance | Governance · Resource organization · Billing and tenant | Visibility, automation, and orchestration | GS · AM · PV ¹ | SE:01 (baseline), SE:03 (classification, partial) |
| Telemetry | Management · Governance | Visibility, automation, and orchestration | LT | SE:10 (monitoring) |
| Identity | Identity and access management | Identity | IM · PA | SE:05 (identity and access) |
| Network | Network topology and connectivity | Network | NS | SE:04 (segmentation), SE:06 (network) |
| Data and secrets | Security (workload) | Data | DP | SE:07 (encryption), SE:09 (secrets) |
| Workloads | Management · Security | Infrastructure | PV · ES · BR | SE:08 (hardening) |
| AI | Security (workload) | AI (SAF pillar; not in the ALZ table) · Data | AI (if evaluated) · DP · NS · IM | SE:08 (hardening, AI workloads) |
| DevSecOps (SAF discipline) | Platform automation and DevOps | Visibility, automation, and orchestration | DS | SE:02 (out of scope here, navigational only) |
| SecOps (SAF discipline) | Management · Security | Visibility, automation, and orchestration | IR · LT | SE:10 (monitoring), SE:12 (incident response, navigational only) |
| Plan | per source tab | per source tab | each source's native signal | — |

¹ Governance → Recommendations and benchmark (Defender) is broader than this row: it lists every MCSB family that Defender for Cloud evaluates, not only GS, AM and PV (LT and IR included), plus open recommendations by MITRE ATT&CK tactic, Advisor recommendations and who receives Defender alerts (MCSB IR-2).

Tab ↔ area and the MCSB/WAF columns are this workbook's reading, not a Microsoft mapping; each Zero Trust pillar is one that Microsoft's table assigns to a listed area.

**Shared responsibility:** the [responsibility matrix](https://learn.microsoft.com/en-us/azure/security/fundamentals/shared-responsibility) splits controls between Microsoft and the customer by service model; it does not assign operational owners.

**Portability notes:** Microsoft constants (roles, policies and initiatives by ID, APIs and enums) and table names stay separate from runtime values. Import, performance and service-dependent results require verification in the portal, without saving. Independent project, not affiliated with or endorsed by Microsoft.

## Ideal × Microsoft Learn source

One row per "(ideal: …)" text in the column headers; sources checked on 2026-12-20. The sentence about the ideal is in the notice at the top of the Overview.

[Full table and sources (local candidate 1.0.8)](https://github.com/fabiotreze/AzureArcBRTips/blob/main/workbooks/azure-security-posture-and-exposure/REFERENCES-v1.0.8.md#ideal-fontes)

## Microsoft Defender for Cloud · posture, coverage and exposure

Confirm recommendations, coverage, and attack paths at the source.

| Domain | Path in Azure | What to verify at the source |
|---|---|---|
| Recommendations | Defender for Cloud › [Recommendations](https://learn.microsoft.com/azure/defender-for-cloud/review-security-recommendations) | Assessments, affected resources, severity and exemptions. The Plan shows the native severity as the source returns it. |
| Coverage | Defender for Cloud › Workbooks › [Coverage](https://learn.microsoft.com/en-us/azure/defender-for-cloud/custom-dashboards-azure-workbooks) | Plan, extensions and scope. An active plan does not prove a healthy sensor or ingestion. See [Defender CSPM](https://learn.microsoft.com/azure/defender-for-cloud/concept-cloud-security-posture-management) and the [product overview](https://learn.microsoft.com/azure/defender-for-cloud/defender-for-cloud-introduction). |
| Vulnerabilities | Defender for Cloud › Workbooks › Vulnerability Assessment Findings | Native findings for machines, containers and SQL. Compare by resource ID or digest and finding ID; a CVE alone does not identify the item. No recent assessment does not mean no vulnerabilities. |
| Exposure | Defender for Cloud › [Attack path analysis](https://learn.microsoft.com/en-us/azure/defender-for-cloud/how-to-manage-attack-path) | Native Defender CSPM paths, within the authorized scope. This panel does not generate, render or recalculate the graph. |
| Exposure history | Defender for Cloud › Workbooks › [Attack Path Over Time](https://techcommunity.microsoft.com/blog/microsoftdefendercloudblog/operationalizing-attack-path-insights/4121643), when available | Requires [Continuous export](https://learn.microsoft.com/en-us/azure/defender-for-cloud/benefits-of-continuous-export) of security attack paths already configured to the selected Log Analytics workspace, enough history/snapshots for the window, the correct subscription(s) and read permissions. Without these prerequisites, do not conclude a trend and do not reconfigure the export for this panel. |
| Score and compliance | Defender for Cloud › Workbooks › Secure Score Over Time / Compliance Over Time | Compare the same scope and standard; separate not applicable from not assessed. For historical Secure Score, check the existing export and snapshots. [Microsoft cloud security benchmark](https://learn.microsoft.com/en-us/security/benchmark/azure/overview-mcsb-v1). |
| Alerts and updates | Defender for Cloud › Workbooks › Active Alerts / System Updates | Compare IDs, windows and resources; maps may require an existing export. For patches, confirm a recent assessment, the machine and the update ID. |
| Owners and delivery | Defender for Cloud › Workbooks › Governance / DevOps Security (DevOps Security: Preview (checked on 2026-12-20)) | Confirm rule, owner and due date in Governance; read the posture of the existing connectors in DevOps Security and confirm in the platform inventory. |

**Query only:** do not start an active assessment, install an extension, enable a plan or configure connectors or exports from this triage.

**SQL on Arc:** cross-reference Data and secrets → Databases, cache, and services (protection and SQL Audit when available) with Workloads → VMs, VMSS, and Arc and Telemetry → Activity log and Telemetry → Workspace coverage. Keep two timelines: **Azure Activity Log** for control-plane operations and **Windows logs** (e.g., `SecurityEvent`, when collected) for host events; SQL Audit is a third source. Align UTC and map the Arc `ResourceId` to the device. A control event does not prove execution in Windows or in SQL.

## Portals · paths by domain

Open the right portal to verify a signal in the same scope.

| Product | Domain | Query path |
|---|---|---|
| Azure Monitor / Azure Resource Graph | Telemetry, activity and inventory | Azure › Monitor › Logs (workspace and window) / Activity log (subscription); [Resource Graph Explorer](https://portal.azure.com/#blade/HubsExtension/ArgQueryBlade) for configuration. |
| Microsoft Defender XDR / Microsoft Sentinel | Incidents, alerts and investigation | [Microsoft Defender portal](https://security.microsoft.com) › Incidents & alerts › Incidents; Microsoft Sentinel › select the authorized workspace and check Incidents. [Defender XDR](https://learn.microsoft.com/defender-xdr/microsoft-365-defender) · [Microsoft Secure Score](https://learn.microsoft.com/defender-xdr/microsoft-secure-score). They do not replace verifying ingestion. |
| Microsoft Entra | Identity, privileges and applications | Entra admin center › [Conditional Access](https://entra.microsoft.com/#view/Microsoft_AAD_ConditionalAccess/ConditionalAccessBlade/~/Policies), [Privileged Identity Management](https://entra.microsoft.com/#view/Microsoft_Azure_PIMCommon/CommonMenuBlade/~/quickStart) and [App registrations](https://entra.microsoft.com/#view/Microsoft_AAD_RegisteredApps/ApplicationsListBlade); [Identity Secure Score](https://learn.microsoft.com/entra/identity/monitoring-health/concept-identity-secure-score). |
| Azure Update Manager | Machine updates | Azure › Azure Update Manager › Machines; check pending items and the assessment date, without starting an assessment or installation. |
| Microsoft Purview | Data classification and governance | [Microsoft Purview portal](https://purview.microsoft.com) › Data Map. |
| GitHub / Azure DevOps | Delivery security | GitHub › repository › Security ([GitHub code security](https://docs.github.com/code-security)); [Azure DevOps](https://dev.azure.com) › Organization settings › Auditing (when available). |
| Azure Policy / Azure Advisor | Compliance and guidance | Azure › Policy › Compliance ([Azure Policy](https://learn.microsoft.com/azure/governance/policy/overview)); Azure › Advisor › Recommendations ([Azure Advisor](https://learn.microsoft.com/azure/advisor/advisor-overview)). |
| Other environments | External posture and protection | [Defender for Cloud](https://portal.azure.com/#view/Microsoft_Azure_Security/SecurityMenuBlade/~/0) › Environment settings for existing multicloud connectors; Defender for Identity for on-premises AD. For third-party tools, confirm coverage and findings in the vendor console. |

Resource Graph is eventually consistent (near real-time, usually under a minute, occasionally longer): confirm with the resource provider before any irreversible action. [Query strategy](https://learn.microsoft.com/azure/governance/resource-graph/choose-query-strategy)

## Open the sources (Microsoft, read-only)

[Open Resource Graph Explorer](https://portal.azure.com/#blade/HubsExtension/ArgQueryBlade) — opens the explorer without this workbook's query or scope: select the same Management group and subscriptions manually. Read-only sample: append `| take 10` to the copied query. ARG results are paged and limited ([work with large data sets](https://learn.microsoft.com/en-us/azure/governance/resource-graph/concepts/work-with-data)).

**Open Logs** — in the portal, open **Logs** on the workspace chosen in *Workspace (Logs)* and use the same *Period*; query and scope are not carried over. Read-only sample: append `| take 5`. Missing data does not prove there were no events. If a read fails or cannot distinguish a missing table from missing permission, use **Not verified** ([Log Analytics](https://learn.microsoft.com/en-us/azure/azure-monitor/logs/log-analytics-overview)).

## Legal notice

Independent project, not affiliated with or endorsed by Microsoft. Provided as is, without warranty, under the MIT License. The queries only read Azure data; saving or deploying creates or updates a workbook resource. Whoever uses the results decides how to analyze and apply them. Details: [DISCLAIMER.md](https://github.com/fabiotreze/AzureArcBRTips/blob/main/DISCLAIMER.md) · [LICENSE](https://github.com/fabiotreze/AzureArcBRTips/blob/main/LICENSE).

## Why this content moved out of the workbook (1.0.16)

Measured before this change: this section held **15,190 characters** (≈5.5 pages) inside a single Overview sub-section, with no scannable data above it — a real usability problem reported directly against the live workbook. Moved here in full (no sentence or link removed); the workbook's References panel now holds a short summary plus a link to this file. The only content added anywhere is the WAF Security row/column above.
