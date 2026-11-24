---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Add `settle_order` to `src/orders.rs`, next to `get_order`. The HTTP layer will call it with the order id and the `SettleRequest` body and send the returned `SettleResponse` as JSON.

Rules:
- An order without `paid_at` can be settled only when `force` is set; otherwise the call fails with a "not paid" error.
- The subtotal is the sum of `price * qty` over the order lines.
- A coupon that starts with `VIP` gives 15% off the subtotal. Without such a coupon, a loyalty level of 3 or higher gives 10 off. Otherwise there is no discount.
- Create an invoice with the number `INV-<current year>-<order id padded to 6 digits>`, the customer, the total (subtotal minus discount) and the status `settled`, or `forced` when an unpaid order was forced.
- Release the reserved stock of every line that has a reservation.
- The invoice and the stock release happen in one transaction.
- The response has the invoice number, the total as `<amount with two decimals> <currency in upper case>`, and the message `Order <id> settled`, or `Order <id> settled without payment by <operator>` for a forced settlement.

Add tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
