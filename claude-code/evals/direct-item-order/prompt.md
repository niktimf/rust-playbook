---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Write the invoice module in `src/invoice.rs`. An invoice arrives as text, one line item per line in the form `<sku>;<quantity>;<unit price in cents>`.

- `parse_line` turns one text line into a line item. A line without three fields, a quantity or price that is not a number, or a zero quantity is an error that names the problem.
- `parse_invoice` turns the whole text into an `Invoice` with `parse_line`. Empty text is an error; an error in a line reports the line number.
- `Invoice::total` returns the sum in cents; an overflow is an error.
- `Invoice::apply_coupon(&mut self, code: &str)` applies a coupon once per invoice: `TEN` takes 10% off, `FREESHIP` marks free shipping. The result says which of the two happened; an unknown code or a second coupon is an error.

Add tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
