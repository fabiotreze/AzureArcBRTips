# References and examples — Azure Arc Connected Machine Agent Versions

Static material; opening this annex does not run queries. One row per rule the workbook checks. The excerpt is quoted verbatim from the cited Microsoft Learn page in English, even in this Portuguese edition, because translating it would no longer be a verifiable quote; follow the link to read it in your preferred language. "No clean quote found" means the page supports the rule's general topic but has no single sentence that states it directly — read the full page before relying on the rule. Sources checked on 2026-12-24; re-verify periodically, since Learn pages change.

| Rule | Microsoft Learn source | Supporting excerpt (verbatim, English) |
|---|---|---|
| The release notes page lists each agent version by release month (headings, not a sentence) | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | *No clean quote found* |
| Microsoft recommends staying on the most recent agent version | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | "Microsoft recommends staying up to date with the latest agent version whenever possible." |
| Only agent versions released within the last year are officially supported | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) | "Only Connected Machine agent versions released within the last year are officially supported by the product group." |
| The final agent version compatible with a deprecated OS stays serviced for 12 months after its release | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) | "Microsoft continues to support and service the final compatible agent version for 12 months after the final agent release." |
| Automatic upgrade requires agent 1.67 or later | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | "Azure Connected Machine agent version 1.67 or later is required." |
| Automatic upgrades roll out in batches during off-peak hours | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/automatic-agent-upgrade) | "Upgrades roll out in batches across regions and initiate during off-peak hours to help maintain stability and minimize disruption." |
| The agent communicates outbound to Azure over TCP port 443 | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/network-requirements) | "The Azure Connected Machine agent for Linux and Windows securely communicates outbound to Azure Arc over TCP port 443." |
| *.his.arc.azure.com must always be reachable for metadata and hybrid identity services | [Learn](https://learn.microsoft.com/azure/azure-arc/servers/network-requirements) | "Metadata and hybrid identity services." |

## Release-window claim matrix

The sources below were checked on 2026-12-29.

| What the workbook shows | Where | Evidence | Learn source | Status | Boundary case and response |
|---|---|---|---|---|---|
| An age band by documented agent series, independent of the target | Inventory | `agent-release-window` semantic fixtures | [Notes](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes) and [archive](https://learn.microsoft.com/azure/azure-arc/servers/agent-release-notes-archive) | Sustained for the date logic | An unlisted series is unconfirmed. A month that straddles the UTC cutoff is not marked outside the window. |
| An age band and month/year for documented Microsoft SQL extension versions | Extensions | `sql-release-window` date, display and selection fixtures | [Dated SQL releases](https://learn.microsoft.com/sql/sql-server/azure-arc/release-notes#release-notes-by-date) | Sustained for the date logic | Unconfirmed versions are omitted from this view, with a message when none are documented. Other extensions do not show this view. The catalog and update target are evaluated separately. |
| OS and architecture support stay outside the date calculation | Rules and Inventory | Both release views classify documented dates only | [OS support and deprecation](https://learn.microsoft.com/azure/azure-arc/servers/prerequisites#azure-connected-machine-agent-os-support-and-deprecation) | Not proven for individual servers | The final compatible release must be checked for that OS and architecture. The workbook does not infer a support end date. |
| A minimum version narrows the list for any selected extension | Extensions | Catalog filter fixtures for `ext-available` | [Extension and OS documentation](https://learn.microsoft.com/azure/azure-arc/servers/manage-vm-extensions#extensions) | Sustained for the list filter | The floor does not assess support or upgrade eligibility. With no valid installed version, Automatic shows all. |

**Verdict:** ready for portal verification. Live Resource Graph execution and portal rendering of the new views and filter are not verified.
