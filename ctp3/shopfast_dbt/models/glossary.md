{% docs gross_revenue %}
**Gross revenue (EUR)** — the full amount a customer pays for an order. This includes VAT and shipping, and is counted before any refunds.
Owner: Head of Sales · Steward: Karim Benali · Status: approved (2026-11-10)
{% enddocs %}

{% docs net_revenue %}
**Net revenue (EUR)** — the amount left after refunds and VAT are taken out. Shipping fees are still included.

Formula: `(gross_revenue_eur - refunded_eur) / (1 + applicable VAT rate)`. In the current `fct_orders` model, the VAT rate is assumed to be 20%. For example, if the gross amount is €120 and the customer gets a €12 refund (including VAT), net revenue is €90.

Owner: Sara Martin (Head of Sales) · Finance stakeholder: Paul Girard · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs active_customer %}
**Active customer** — a ShopFast account that has placed at least one order that was not cancelled in the last 12 months.

For campaigns, Sales can also use a separate group of customers who ordered in the last 6 months. This group uses the same rule about cancelled orders, but it is not the official company-wide definition of an active customer.

Owner: Sara Martin (Head of Sales) · Finance stakeholder: Paul Girard · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs churned_customer %}
**Churned customer** — an account that had at least one order that was not cancelled before, but has not had one in the last 12 months. An account with no qualifying orders at all is not counted as churned.

Owner: Sara Martin (Head of Sales) · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs customer %}
**Customer** — a ShopFast account identified by `customer_id`. One person can have more than one account, and we keep those accounts separate unless an identity-matching rule has been approved.

Owner: Sara Martin (Head of Sales) · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs order %}
**Order** — a ShopFast purchase record identified by `order_id`. If an order is cancelled, it still stays in the records, but it does not count as activity when we decide whether a customer is active or churned.

Owner: Sara Martin (Head of Sales) · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs recently_active_customer %}
**Recently active customer** — an account with at least one order that was not cancelled in the last 6 months. Sales uses this group for campaigns, but it is different from the official company-wide active-customer definition.
Owner: Sara Martin (Head of Sales) · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}

{% docs revenue_incl_vat %}
**Revenue incl. VAT (EUR)** — the amount the customer paid, minus any refunds, with VAT included. Sales uses this amount to calculate commissions.
Owner: Sara Martin (Head of Sales) · Steward: Karim Benali · Status: approved (2026-11-25)
{% enddocs %}
