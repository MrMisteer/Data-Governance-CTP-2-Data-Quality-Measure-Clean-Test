# Erasure runbook — DSAR-2026-014 (Camille Rousseau)

**Request received:** 1 December 2026  
**Deadline:** 1 January 2027 (one month from receipt; GDPR Art. 12.3)  
**Decision owner:** Customer Operations Data Owner (role assigned; no named person in the lab)  
**DPO:** Privacy mailbox received the request on 1 December; named DPO and formal sign-off are not available in the lab  
**Custodian:** `shopfast_admin` (database custodian)  
**Steward:** ShopFast Data Steward (role assigned; no named person in the lab)

## 1. Identify the person (all accounts)

| System / table | How we searched | IDs found |
|---|---|---|
| `raw.customers` and customer CSV copies | Exact email match, checked against normalized name/address; also checked duplicate-email records | `10423`, `11233` (two accounts with the same email) |

## 2. Inventory and disposition

| Where | What | Action | Legal reason if kept | Rows / notes |
|---|---|---|---|---|
| `raw.customers` | Account profile, contact details, birth date, address, consent and loyalty attributes | DELETE | — | 2 accounts |
| `raw.orders` | Order date/status, shipping country and totals; customer link removed | ANONYMISE + KEEP | Keep minimum transaction evidence for the requested 10-year invoice/accounting period; no customer ID remains | 9 orders |
| `raw.payments` | Payment date, method, amount, currency and status; card suffixes removed | ANONYMISE + KEEP | Keep minimum payment evidence for the 10-year invoice/accounting period; card suffix is not required | 9 payments; 5 non-empty suffixes cleared |
| `raw.order_items` | Product, quantity and unit-price invoice lines; linked only by retained order number | KEEP | Invoice line evidence for 10 years; no customer ID or contact field is present | 15 lines |
| `raw.support_tickets` | Two messages, including contact details, address and a birth date in agent notes | DELETE | No retention exception identified for these tickets | 2 tickets |
| `raw.marketing_campaign_export` | Campaign row with account ID, email, first name and tier | DELETE | Direct-marketing objection; remove from active campaign list and stop sends | 1 row |
| `analytics.customers` | Derived customer profiles | DELETE | Analytics copy is not needed for invoice retention | 2 rows |
| `analytics.orders` | Derived order history | DELETE | Analytics copy is not needed for invoice retention | 9 rows |
| `ctp3/shopfast_dbt/shopfast.duckdb` | `dim_customers`, `stg_customers`, `fct_orders`, `stg_orders`, `stg_payments`, `stg_order_items` | REBUILD / FILTER | Derived warehouse copies are not needed for invoice retention | Removed 2 customer rows, 9 order rows, 9 payment rows and 15 item rows |
| `data/customers.csv`; `ctp2/customers_clean.csv` | Duplicate customer profiles | DELETE | — | 2 rows from each file |
| `data/orders.csv` | Invoice-supporting order rows | ANONYMISE + KEEP | 10-year invoice/accounting period; customer ID blanked | 9 rows |
| `data/payments.csv` | Invoice-supporting payment rows | ANONYMISE + KEEP | 10-year invoice/accounting period; card suffixes cleared | 5 values cleared; other target rows already blank |
| `data/order_items.csv` | Invoice line items | KEEP | Needed to support retained invoice details for 10 years | 15 rows |
| `data/support_tickets.csv` | Original ticket messages and notes | DELETE | No retention exception identified | 2 rows |
| `data/marketing_campaign_export.csv` | Active campaign contact | DELETE | Direct-marketing objection | 1 row |
| `pii_findings.csv`; `support_tickets_redacted.csv` | Ticket-linked detection text and ticket metadata | REGENERATE | Old ticket-linked output is removed; regenerated output contains no erased tickets | 6 old findings and 2 ticket rows removed |
| GX expectations and reports | Two customer IDs in the expectation set and rendered validation outputs | ANONYMISE | Stale test evidence should not retain linkable customer IDs | 2 IDs removed from the expectation file; 18 values redacted in 9 rendered files |
| `ctp4/erasure_request_10423.txt`; this runbook; `ctp4/erase_10423.sql` | Request evidence and case/account reference | KEEP RESTRICTED | Minimal evidence of the request and its handling (GDPR accountability); proposed review after 5 years, pending DPO approval | 1 request; access limited to Owner/DPO/Custodian/Steward |
| `payments_batch_2.csv`; `ctp2/payments_batch_2.csv`; `data/products.csv` | Checked for the identified account/order/payment records | NO MATCH | — | No change |
| `ctp3/shopfast_dbt/logs/dbt.log` | Numeric matches were timestamp fragments, not account IDs | KEEP | No target data found | No change |
| Backups and logs | No local backup dump found; active PostgreSQL Docker volume was updated. External backup catalogs and email-provider lists are not available in this lab | VERIFY EXTERNAL COPIES | Apply the same erasure at the next restore/backup rotation; cannot certify external copies from this workspace | External confirmation required |

The order/payment datasets do not contain a separate invoice document or invoice-issue-date field. Keep only the listed financial fields for 10 years from the applicable invoice date; the DPO must confirm the exact per-record expiry dates.

## 3. Execution

`ctp4/erase_10423.sql`, executed on 1 December 2026 by the database custodian as `shopfast_admin`. The script uses one transaction and writes action names, table/file names, row counts and legal reasons to `governance.erasure_log`; it does not write names, emails, account IDs, ticket IDs or order IDs to the log.

The first execution was followed by verification, which found that the two source account rows were still present. The SQL was corrected to delete `raw.customers` and re-applied as a second atomic transaction. The final state was verified below; the overall processing therefore used two transactions rather than one end-to-end transaction.

## 4. Verification

Database checks after the corrective execution:

- `raw.customers`: 0 matching accounts; `raw.support_tickets`: 0 target tickets; `raw.marketing_campaign_export`: 0 campaign rows.
- `raw.orders`: all 9 invoice-supporting rows remain with a NULL customer link.
- `raw.payments`: all 9 invoice-supporting rows remain; 0 target rows have a card suffix.
- `raw.order_items`: 15 invoice lines remain.
- `analytics.customers` and `analytics.orders`: 0 matching rows.
- `governance.erasure_log`: 27 entries; 0 entries contain a searched name, email, account ID, ticket ID or order ID.

The dbt build completed with 23 passes, 1 warning in `assert_payments_in_euros` (five rows) and no errors. After rebuilding, the target account/order IDs were absent from all six dbt models.

The Presidio scan was re-run against the updated support-ticket CSV (420 tickets). The generated findings and redacted extract contain no rows for the erased tickets. The scan still reports PII in other customers' tickets; those findings are unrelated to this request.

No local backup dump was found. The Owner/Custodian must confirm any off-workspace backups and external campaign-provider lists before treating the request as complete across those systems.

## 5. Answer to the customer (5 lines)

```text
Hello Camille,
We deleted both account records, your support tickets and your active campaign entry from the ShopFast data and local copies we identified.
We retained only the order, payment and invoice-line records needed for accounting, after removing account links and card suffixes.
Those financial records are kept for 10 years from each invoice date; a restricted copy of this request remains as compliance evidence.
Regards, ShopFast Privacy Team
```
