---
applyTo: "workbooks/*.json,templates/*.json,scripts/*.ps1"
---
# Query logic review checklist

Recurring bug classes found across the full-repo audit (posture, agent-support, payg-readiness,
reconciliation, shared test scripts). Check every new or edited query against this list before
calling a review done; cite the official source for each threshold or enum claimed.

1. **Azure Resource Graph operator support.** `mv-apply` is valid Log Analytics/Sentinel/ADX KQL but
   is **not** supported by Azure Resource Graph (`queryType=1`/ARG calls fail with
   `ParserFailure, token: mv-apply`). Use `mv-expand <col> to typeof(string)` then
   `summarize <aggregates>, <other-cols>=any(<other-cols>) by <unique-id>` to re-collapse one row per
   entity.
2. **Estimate vs. exact aggregation.** `dcount()` is an estimate (HyperLogLog), not an exact count; it
   drifts measurably at fleet scale (observed 0.1–0.8% error at 1.5k–14k rows in synthetic tests). Use
   `count()` after deduplicating by the entity key whenever a panel claims an exact total or percentage.
3. **Exclude terminal/non-actionable states explicitly**, don't rely on an implicit "else" branch:
   - Advisor `properties.recommendationStatus`: exclude `Completed`, `Postponed`, `Dismissed` before
     counting "active" recommendations.
   - ARM async operation/provisioning states: `Succeeded`, `Failed` and `Canceled` are all terminal;
     only unlisted values mean "still running" — `Canceled` must not fall into an "in progress" branch.
   - Enums with 3+ states must not be collapsed to 2 (e.g. SQL Server ESU license
     `activationState`: `Inactive`/`Active`/`Terminated` — `Terminated` is often an expected end state,
     not the same finding as `Inactive`).
4. **Two similarly-worded thresholds are not interchangeable.** Verify each number against its own
   official source before reusing it elsewhere, even when the context looks related (e.g. a 30-day
   PAYG recurring-billing threshold and a 45-day ESU certificate-expiration threshold are two different
   Microsoft Learn pages; copying one over the other is a regression, not a simplification).
5. **Numeric floors/baselines age.** Re-check version floors, support tables and lifecycle dates against
   current CVE/MSRC/Learn pages at each release — don't carry forward a previously-safe value.
6. **Symmetric normalization in joins.** If one side of a join strips a suffix, changes case, or
   otherwise transforms a key, the other side — and every sibling query performing the same kind of
   match — must apply the identical transform. Audit all siblings, not just the one being fixed.
7. **Cross-tenant/cross-scope join safety.** A constant join key (e.g. `joinKey=1`) used to cross-join
   two ARG result sets is only safe when the query's scope is guaranteed single-tenant. If the query can
   run across multiple tenants/subscriptions (Azure Lighthouse, management-group scope), the join must
   also be scoped by a real identity column (`tenantId`, `subscriptionId`), never left as an unscoped
   cartesian match — label any residual cross-scope result as a candidate, not a confirmed match.
8. **Version banner vs. CHANGELOG vs. ARM `contentVersion` must agree literally.** Compare the exact
   string shown in the in-workbook header/banner against the newest CHANGELOG heading and the template's
   `contentVersion` — this has regressed more than once (a banner left one version behind after a bump).
9. **"Empty grid = healthy" claims need an explicit scope caveat.** Document precisely which signals a
   summary/attention panel evaluates (and which it doesn't — e.g. Advisor, Policy, OS support) so an
   empty result isn't read as broader coverage than the query actually provides.
10. **Classify every finding as one of three kinds** and say which: a confirmed bug (behavior contradicts
    an official source, a documented claim or another provable part of the pipeline), a documented
    limitation risk (the behavior is correct but needs a caveat), or cosmetic/consistency (presentation
    or naming without a data change). Only the first requires a logic change. Mark unverified
    interpretations as limitations, not as confirmed bugs.
11. **Dead/unreachable branches.** Check that every `case()` branch or classification value is reachable
    given upstream `where` filters in the same pipeline — a branch computed after a filter that already
    excludes it will never fire, silently breaking any legend/README claim that it can.
12. **Propagate a sibling fix.** Before closing a fix to one panel's query, grep for every other panel in
    the same workbook that independently recomputes the same underlying signal (e.g. an edition/SKU
    exclusion added to one "gap" panel but not to three siblings that recompute the same gap).
13. **ARM property name casing is significant.** Don't deduplicate or pattern-match property paths while
    ignoring case (`properties.status` and `properties.Status` are different lookups unless the source
    API is confirmed case-insensitive).
14. **Resync date/version together.** When bumping a version, update the CHANGELOG heading date, the
    root project-catalog "last revision" date/order, and the template `contentVersion` in the same
    change — a stale date in just one place breaks the catalog's "most recent first" ordering.
