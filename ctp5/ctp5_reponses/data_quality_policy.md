# ShopFast — Data Quality Policy (1 page)

**Version** 1.0 · **Owner** CDO · **Approved by the Data Council on** 2026-12-02 · **Review** every 12 months

## 1. Purpose
In the cents incident a payments change multiplied every revenue figure by 100 and nobody was warned, because quality was nobody's job. This policy makes data quality an explicit, measured and owned responsibility.

## 2. Scope
Year 1: gold-tier data only (payments, orders, customers and the marts built on them: fct_orders, dim_customers). Silver and bronze data follow in year 2; ad-hoc files are out of scope.

## 3. Principles (WHAT, not HOW)
- Every gold dataset has a named owner and steward.
- Gold data is tested before it is used, and a failing test is visible to its owner.
- A producer publishes a contract; a breaking change is never shipped without consumer approval.
- Units, meaning and allowed values are documented next to the data.
- Quality is measured with KPIs and reviewed every month.

## 4. Standards (measurable, apply everywhere)
| Dimension | Standard | Threshold |
|---|---|---|
| Completeness | Mandatory fields are filled | ≥ 99% per field |
| Uniqueness | Primary keys have no duplicates | 100% |
| Validity | Dates in ISO format, categories in the allowed list, amounts in EUR within range | ≥ 99.5% |
| Timeliness | Gold loads delivered before 06:00 Europe/Paris | ≥ 95% of days |

## 5. Roles (RACI)
| Activity | Owner | Steward | Custodian | Data Council |
|---|---|---|---|---|
| Define standards and thresholds | A | R | C | C |
| Write and run the tests | I | A | R | I |
| Fix a quality incident | A | R | R | I |
| Approve a breaking change | A | R | C | I |
| Review KPIs and exceptions | R | C | I | A |

## 6. Incident handling
Severity 1 (wrong figures reach executives or customers): owner alerted at once, fix or rollback within 4 hours. Severity 2 (a gold test fails, no external impact): fix within 1 working day. Severity 3 (a silver issue or cosmetic problem): fix within 2 weeks. Details: see the CTP 2 severity table.

## 7. Procedures (HOW — links)
`contracts/payments.yaml` (data contract, tested in CI) · dbt tests and `tests/assert_payments_in_euros.sql` · `check_governance.py` · `governance_kpis.csv` (monthly scorecard).

## 8. Exceptions and review
Only the Data Council can grant an exception, for 3 months maximum, in writing with the owner's name. The policy is reviewed every 12 months or after a severity 1 incident.
