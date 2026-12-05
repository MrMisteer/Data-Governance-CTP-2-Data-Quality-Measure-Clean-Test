# Reply to the payments team: how to ship cents safely

1. Do not rename or replace `amount`: a unit change is BREAKING, so the contract check in CI goes red and the PR needs the approval of the payments team AND Finance (CODEOWNERS).
2. 2026-12-09, contract v1.1.0: add `amount_cents` as a NEW OPTIONAL integer field and keep sending `amount` in euros; this is compatible, so the checks stay green.
3. 2026-12-09 to 2027-01-29, migration period: fct_orders, the Finance report, the Sales dashboard and the churn model switch to `amount_cents`; we add a test that `amount_cents = round(amount * 100)` and announce `amount` as deprecated with an end date.
4. 2027-02-01, contract v2.0.0: remove `amount`, only after Finance and Sales confirm they have migrated; this major version needs a written migration plan and approval by the owners (Paul Girard, Sara Martin).
5. Throughout: the quality rules (no payment above 2,000 EUR, average between 50 and 500) stay on `amount` until it is removed, so a batch in cents is rejected before it reaches the dashboards.
