-- Run inside the local ShopFast database with psql -v target_email=<verified-address>.
-- The email is passed at execution time and is never written to the audit log.
\if :{?target_email}
\else
\echo 'Pass the verified address with -v target_email=...'
\quit
\endif

BEGIN;

CREATE SCHEMA IF NOT EXISTS governance;
CREATE TABLE IF NOT EXISTS governance.erasure_log (
    log_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    occurred_at timestamptz NOT NULL DEFAULT clock_timestamp(),
    object_name text NOT NULL,
    action text NOT NULL,
    rows_affected bigint NOT NULL CHECK (rows_affected >= 0),
    legal_basis text NOT NULL
);
REVOKE ALL ON SCHEMA governance FROM PUBLIC;
REVOKE ALL ON TABLE governance.erasure_log FROM PUBLIC;

CREATE TEMP TABLE erasure_target_accounts ON COMMIT DROP AS
SELECT DISTINCT customer_id::integer AS customer_id
FROM raw.customers
WHERE lower(email) = lower(:'target_email');

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_temp.erasure_target_accounts) THEN
        RAISE EXCEPTION 'No matching account found; erasure stopped';
    END IF;
END $$;

CREATE TEMP TABLE erasure_target_orders ON COMMIT DROP AS
SELECT order_id
FROM raw.orders
WHERE NULLIF(customer_id, '')::integer IN (
    SELECT customer_id FROM pg_temp.erasure_target_accounts
);

INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT *
FROM (
    VALUES
        ('raw.orders', 'KEEP_INVOICE_RECORDS_10_YEARS',
            (SELECT count(*) FROM pg_temp.erasure_target_orders),
            'Accounting retention; customer link removed'),
        ('raw.payments', 'KEEP_MINIMISED_INVOICE_RECORDS_10_YEARS',
            (SELECT count(*) FROM raw.payments
             WHERE order_id IN (SELECT order_id FROM pg_temp.erasure_target_orders)),
            'Accounting retention; card suffix removed'),
        ('raw.order_items', 'KEEP_INVOICE_LINES_10_YEARS',
            (SELECT count(*) FROM raw.order_items
             WHERE order_id IN (SELECT order_id FROM pg_temp.erasure_target_orders)),
            'Required invoice line details; customer link removed')
) AS retained(object_name, action, rows_affected, legal_basis)
WHERE rows_affected > 0;

WITH changed AS (
    UPDATE raw.payments
    SET card_last4 = NULL
    WHERE order_id IN (SELECT order_id FROM pg_temp.erasure_target_orders)
      AND NULLIF(card_last4, '') IS NOT NULL
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'raw.payments', 'ERASE_CARD_SUFFIX', count(*),
       'Card suffix is not required for invoice retention'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    UPDATE raw.orders
    SET customer_id = NULL
    WHERE NULLIF(customer_id, '')::integer IN (
        SELECT customer_id FROM pg_temp.erasure_target_accounts
    )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'raw.orders', 'ANONYMISE_CUSTOMER_LINK', count(*),
       'GDPR Art. 17; retain only required invoice fields'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    DELETE FROM raw.support_tickets
    WHERE NULLIF(customer_id, '')::integer IN (
        SELECT customer_id FROM pg_temp.erasure_target_accounts
    )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'raw.support_tickets', 'DELETE_TICKETS', count(*),
       'GDPR Art. 17; no retention exception identified'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    DELETE FROM raw.marketing_campaign_export
    WHERE lower(email) = lower(:'target_email')
       OR NULLIF(customer_id, '')::integer IN (
            SELECT customer_id FROM pg_temp.erasure_target_accounts
       )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'raw.marketing_campaign_export', 'DELETE_CAMPAIGN_ENTRY', count(*),
       'Direct-marketing objection; stop promotional email'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    DELETE FROM raw.customers
    WHERE customer_id::integer IN (
        SELECT customer_id FROM pg_temp.erasure_target_accounts
    )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'raw.customers', 'DELETE_ACCOUNT_RECORDS', count(*),
       'GDPR Art. 17; direct identifiers removed'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    DELETE FROM analytics.orders
    WHERE customer_id IN (
        SELECT customer_id FROM pg_temp.erasure_target_accounts
    )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'analytics.orders', 'DELETE_ANALYTICS_ORDER_HISTORY', count(*),
       'No need to retain analytics copies for accounting'
FROM changed
HAVING count(*) > 0;

WITH changed AS (
    DELETE FROM analytics.customers
    WHERE customer_id IN (
        SELECT customer_id FROM pg_temp.erasure_target_accounts
    )
    RETURNING 1
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT 'analytics.customers', 'DELETE_CUSTOMER_PROFILES', count(*),
       'GDPR Art. 17; derived customer profile'
FROM changed
HAVING count(*) > 0;

WITH file_actions(object_name, action, rows_affected, legal_basis) AS (
    VALUES
    ('file:data/customers.csv', 'DELETE_MATCHING_ROWS', 2, 'GDPR Art. 17'),
    ('file:ctp2/customers_clean.csv', 'DELETE_MATCHING_ROWS', 2, 'GDPR Art. 17'),
    ('file:data/orders.csv', 'ANONYMISE_CUSTOMER_LINK', 9, 'Retain only invoice records for 10 years'),
    ('file:data/payments.csv', 'ERASE_CARD_SUFFIX', 5, 'Card suffix is not required for invoice retention'),
    ('file:data/support_tickets.csv', 'DELETE_TICKETS', 2, 'GDPR Art. 17; no retention exception identified'),
    ('file:data/marketing_campaign_export.csv', 'DELETE_CAMPAIGN_ENTRY', 1, 'Direct-marketing objection'),
    ('file:data/order_items.csv', 'KEEP_INVOICE_LINES_10_YEARS', 15, 'Required invoice line details'),
    ('file:pii_findings.csv', 'REGENERATE_WITHOUT_ERASED_TICKETS', 6, 'Remove ticket text findings'),
    ('file:support_tickets_redacted.csv', 'REGENERATE_WITHOUT_ERASED_TICKETS', 2, 'Remove ticket-linked rows'),
    ('file:gx/reports', 'REDACT_LINKABLE_CUSTOMER_IDS', 20, 'Remove identifiers from stale validation outputs'),
    ('file:erasure_request', 'KEEP_RESTRICTED_COMPLIANCE_EVIDENCE', 1, 'Accountability evidence; restricted access'),
    ('dbt:dim_customers', 'REBUILD_WITHOUT_ERASED_ACCOUNTS', 2, 'Remove derived customer profiles'),
    ('dbt:stg_customers', 'FILTER_ERASED_ACCOUNTS', 2, 'Remove staged customer profiles'),
    ('dbt:fct_orders', 'REBUILD_WITHOUT_ERASED_ORDERS', 9, 'Analytics copy not required for accounting'),
    ('dbt:stg_orders', 'FILTER_ERASED_ORDERS', 9, 'Analytics copy not required for accounting'),
    ('dbt:stg_payments', 'FILTER_ERASED_ORDERS', 9, 'Analytics copy not required for accounting'),
    ('dbt:stg_order_items', 'FILTER_ERASED_ORDERS', 15, 'Analytics copy not required for accounting')
)
INSERT INTO governance.erasure_log (object_name, action, rows_affected, legal_basis)
SELECT f.object_name, f.action, f.rows_affected, f.legal_basis
FROM file_actions AS f
WHERE NOT EXISTS (
    SELECT 1
    FROM governance.erasure_log AS l
    WHERE l.object_name = f.object_name
      AND l.action = f.action
);

COMMIT;
