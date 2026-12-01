-- CTP 4 - Exercise 2 (run as shopfast_admin after 00_setup_analytics.sql)
-- Goal: each job sees only what it needs. Check with: python test_access.py

-- 1. Group roles = jobs, not people
DO $$ BEGIN
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'analyst')      THEN CREATE ROLE analyst NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'marketing')    THEN CREATE ROLE marketing NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'data_science') THEN CREATE ROLE data_science NOLOGIN; END IF;
  IF NOT EXISTS (SELECT FROM pg_roles WHERE rolname = 'support_fr')   THEN CREATE ROLE support_fr NOLOGIN; END IF;
END $$;
GRANT analyst TO ana;
GRANT marketing TO mkt;
GRANT data_science TO ds;
GRANT support_fr TO sup_fr;

-- 2. Raw data is not available to PUBLIC or to the exercise roles.
REVOKE ALL ON SCHEMA raw FROM PUBLIC, analyst, marketing, data_science, support_fr;
REVOKE ALL ON ALL TABLES IN SCHEMA raw FROM PUBLIC, analyst, marketing, data_science, support_fr;
GRANT USAGE ON SCHEMA analytics TO analyst, marketing, data_science, support_fr;

-- Clear old table grants so each group gets only the permissions below.
REVOKE ALL ON analytics.customers, analytics.orders
    FROM PUBLIC, analyst, marketing, data_science, support_fr;

-- 3. Analysts get a masked customer view and order data.
CREATE OR REPLACE VIEW analytics.v_customers_masked AS
SELECT
    customer_id,
    left(first_name, 1) AS first_initial,
    CASE
        WHEN email ~ '^[^@]+@[^@]+$'
            THEN regexp_replace(email, '^(.).*(@.*)$', E'\\1***\\2')
        ELSE '[masqué]'
    END AS email_masked,
    country_code,
    loyalty_tier,
    (birth_year / 10) * 10 AS birth_decade
FROM analytics.customers;
GRANT SELECT ON analytics.v_customers_masked TO analyst;
GRANT SELECT ON analytics.orders TO analyst;

-- 4. Marketing gets only the fields needed for opted-in email campaigns.
CREATE OR REPLACE VIEW analytics.v_marketing_audience AS
SELECT customer_id, first_name, email, loyalty_tier
FROM analytics.customers
WHERE has_marketing_consent IS TRUE;
GRANT SELECT ON analytics.v_marketing_audience TO marketing;

-- 5. Data science gets order features keyed by a salted customer hash.
CREATE OR REPLACE VIEW analytics.v_ds_churn_features AS
SELECT
    encode(sha256(convert_to(c.customer_id::text || ':your-salt', 'UTF8')), 'hex') AS customer_key,
    count(o.order_id) AS order_count,
    coalesce(sum(o.total_amount_eur), 0)::numeric(12, 2) AS total_spend_eur,
    coalesce(avg(o.total_amount_eur), 0)::numeric(12, 2) AS average_order_value_eur,
    max(o.order_date) AS last_order_date
FROM analytics.customers AS c
LEFT JOIN analytics.orders AS o ON o.customer_id = c.customer_id
GROUP BY c.customer_id;
GRANT SELECT ON analytics.v_ds_churn_features TO data_science;

-- 6. Support can read only the required columns for French customers.
GRANT SELECT (customer_id, first_name, last_name, phone, country_code)
    ON analytics.customers TO support_fr;
ALTER TABLE analytics.customers ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS support_fr_french_only ON analytics.customers;
CREATE POLICY support_fr_french_only ON analytics.customers
    FOR SELECT TO support_fr
    USING (country_code = 'FR');
