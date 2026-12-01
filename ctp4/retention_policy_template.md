# ShopFast — Data Retention Policy (draft)

**Version:** 0.2 · **Owner:** Customer Operations Data Owner (role only; no named person in the lab) · **Approved by DPO on:** Pending · **Review:** every 12 months

## 1. Purpose and scope
This policy applies the GDPR storage-limitation principle (Art. 5(1)(e)) to ShopFast's PostgreSQL raw and analytics schemas, the listed CSV extracts, dbt marts, application/security logs and backups. Data should stay in the active system only while it is needed for its purpose. Any justified archive must be access-restricted and kept separate from normal operations.

## 2. Retention schedule
| Data category | Example tables | Retention period | Starts from | Legal or business reason | Action at the end (delete / anonymise / archive) |
|---|---|---|---|---|---|
| Customer account | `raw.customers`; customer CSV copies | While the account is active. Remove the operational profile when the account closes; keep only minimum evidence needed for a claim for up to 5 years after the contract ends, if justified. | Account closure / end of contract | Account administration and service delivery; the 5-year restricted evidence period is a proposed limit for legal claims, not a blanket reason to retain the full profile. | Delete the active profile. Archive only necessary claim evidence with restricted access; delete it when the applicable period ends unless a documented legal hold applies. |
| Orders & invoices | `raw.orders`, `raw.payments`, `raw.order_items` | 10 years | Invoice date (the lab has no separate invoice-date field, so the exact expiry for each record must be confirmed by the DPO). | Accounting-record retention; the CNIL explains that billing data must be retained for 10 years under the French Commercial Code (Art. L.123-22). | Keep only the minimum invoice/accounting evidence in a restricted archive; delete or irreversibly anonymise it when the 10 years end, unless a documented legal hold applies. |
| Support tickets | `raw.support_tickets`; `data/support_tickets.csv`; Presidio outputs | While the ticket is open, then 2 years after closure (proposed internal limit; DPO and Owner approval pending). | Ticket closure date | Resolve the request and handle a follow-up complaint while limiting exposure of free-text data. Keep longer only when a specific dispute or legal obligation justifies it. | Delete ticket text and linked scan extracts; retain only anonymous service statistics. Put any necessary dispute record in a restricted archive under a documented hold. |
| Marketing lists | `raw.marketing_campaign_export`; `analytics.v_marketing_audience` | While valid consent remains. Remove on withdrawal/objection without delay. For inactive prospects, maximum 3 years after the last meaningful contact (proposed operational limit; confirm against the applicable CNIL guidance before production use). | Consent withdrawal/objection, or last meaningful contact for an inactive prospect | Use only for the consented marketing purpose; the proposed 3-year cap avoids keeping inactive prospect details indefinitely. | Delete from active campaign lists and exports. Keep only a minimal, access-restricted suppression record if needed to prevent further marketing, with its own documented review period. |
| Analytics aggregates | `analytics.*`; dbt `marts` | Customer-level or pseudonymised records: 12 months from the last refresh/use (proposed internal limit). Truly anonymised aggregate results may be kept for trend reporting, with an annual re-identification-risk review. | Last refresh/use of the customer-level dataset | Limit secondary use and reduce re-identification risk; pseudonymised records are still personal data. | Delete customer-level rows or irreversibly anonymise them. Retain only aggregate results that no longer identify or single out people. |
| Logs & backups | Application/security logs; PostgreSQL/Docker and dbt backups | Logs: 12 months from the event (proposed). Backups: rolling maximum of 35 days from snapshot creation (proposed). | Log event time / backup snapshot time | Logs support security and operational investigations; short rolling backups support recovery without creating indefinite copies. | Purge expired logs and snapshots. On restore, reapply recorded erasure actions before making data available. Document any missed expiry and remediate it. |

The 10-year accounting period is the legal retention period identified by the [CNIL's guidance on data retention](https://www.cnil.fr/fr/passer-laction/les-durees-de-conservation-des-donnees). The other numeric periods above are internal proposals for this lab, not statutory periods; the Data Owner and DPO must approve them before production use. A verified erasure request is handled separately from routine retention: keep only necessary request/decision evidence in a restricted location for up to 5 years after case closure (proposed; DPO approval pending), and do not use that evidence to retain the person's active account or ticket content.

## 3. Legal hold
Deletion may be paused only for a specific, documented reason, such as a current dispute, a binding court/regulatory request, or an audit that requires the records. The Data Owner authorises the hold after DPO/legal review. The DPO may request a hold; a binding authority order must be escalated immediately. The Custodian may place a short temporary pause while written approval is obtained, but cannot decide to retain data indefinitely.

Record each hold in a restricted legal-hold register: unique case reference, systems and data categories in scope, reason/legal basis, requesting and approving roles, start date, next review date, expiry/release condition, affected purge run, and release/deletion evidence. Review holds at least every 90 days and release them as soon as the reason ends. Do not put names, emails, account IDs, ticket text or other personal data in the general `governance.erasure_log`; if a link to a person is necessary, keep it only in the restricted case register. When a hold is released, the Custodian includes the records in the next purge and the Steward checks the result.

## 4. Roles (RACI)
| Activity | Data Owner | DPO | Data Steward | Custodian (`shopfast_admin`) |
|---|---|---|---|---|
| Define retention purposes, periods and schedule changes | A/R | C | C | I |
| Review legal basis and approve the schedule or a retention exception | A | R | I | I |
| Run scheduled purge and record the result | A | I | C | R |
| Check purge counts, exceptions and evidence; escalate failures | A | C | R | C |
| Approve/review a legal hold; authorise its release | A | C | I | R |

**R** = Responsible (does the work); **A** = Accountable (owns the outcome); **C** = Consulted; **I** = Informed. The roles are assigned for this exercise; no named individuals or formal DPO approval are available in the lab.

## 5. Evidence
For each purge, record the policy version, run date, system/table, action, row count, result, executing role and any exception/hold reference. The Steward checks the counts and records the check; failures are reported to the Data Owner and DPO and must be rerun or explained. Keep evidence access-restricted and free of direct identifiers in the general governance log. Retain the restricted hold/case register separately and review its own retention period.
