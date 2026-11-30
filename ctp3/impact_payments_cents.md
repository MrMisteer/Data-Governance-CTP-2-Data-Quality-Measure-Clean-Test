What breaks: payment changes can affect staged payments, order revenue/refunds, customer lifetime  revenue, and all three consuming exposures.
Warn: Paul Girard (Finance/payments), Sara Martin (Sales/customer data), and Karim Benali (analytics steward).
Test to add: reconcile each fct_orders.refunded_eur to the per-order refunded payment total from stg_payments.
Approval: Paul approves payment/revenue semantics; Sara approves customer metrics and the churn-model input contract.
Validation: refresh the dbt docs graph and run the requested selector once the dbt CLI is available.