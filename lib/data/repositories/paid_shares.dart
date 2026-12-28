/// SQL for what a discount leaves of each order. Join it on `order_id`.
///
/// - `paid_share`: the part of the prices that was paid, from 0 to 1. It is
///   below 1 when the order had a discount.
/// - `remaining`: what was paid for the products and has not been refunded yet.
///
/// The discount has no column of its own. It is what `total_price` lacks after
/// adding the refunds back, because a return lowers `total_price`.
const paidShares = '''
  (SELECT
     o.id AS order_id,
     MAX(0.0, o.total_price - o.delivery_fees - o.tax_price) AS remaining,
     CASE WHEN o.sub_total <= 0 THEN 1.0 ELSE
       MIN(1.0, MAX(0.0,
         (o.total_price - o.delivery_fees - o.tax_price
           + IFNULL(r.refunded, 0)) / o.sub_total))
     END AS paid_share
   FROM orders o
   LEFT JOIN (
     SELECT order_id, SUM(total_refund_amount) AS refunded
     FROM order_returns
     GROUP BY order_id
   ) r ON r.order_id = o.id)
''';

/// SQL for the profit of an order line `op` after its share of the discount,
/// with [paidShares] joined as `s`. The stored `profit` ignores the discount.
const netProfit = '(op.profit - op.price * op.quantity * (1 - s.paid_share))';
