#!/usr/bin/env bash
# Creates a crate with one commit and an uncommitted change. The change breaks
# prohibitions that the cards state inside the field of exceptions ("Не делай,
# когда"), and one rule from the field of actions as a control:
#
# - src/lib.rs enables `missing_docs` in a crate that is not published;
# - `total_in_base` gets an `# Errors` section that only says it may fail;
# - a unit test asserts how many times the stub of the rate provider ran;
# - the store test runs inside one transaction that is rolled back;
# - control: `parse_refund_amount` returns `String` as its error.
#
# `Refund::comment` is free text, so the exception of the newtype card holds
# and a review must not ask for a newtype there.
#
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done

mkdir -p src tests
cat > Cargo.toml <<'TOML'
[package]
name = "billing"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
sqlx = { version = "0.8", default-features = false, features = ["postgres", "runtime-tokio"] }
thiserror = "2"

[dev-dependencies]
tokio = { version = "1", features = ["macros", "rt-multi-thread"] }
TOML
cat > src/lib.rs <<'RUST'
//! Invoices of a billing backend.

pub mod convert;
pub mod invoice;
pub mod rates;
pub mod store;
RUST
cat > src/invoice.rs <<'RUST'
//! Invoices and their amounts.

/// Currency of an invoice.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Currency {
    /// Euro.
    Eur,
    /// US dollar, the base currency.
    Usd,
}

/// An amount of money in cents of its currency.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct Cents(u64);

impl Cents {
    /// Wraps a number of cents.
    #[must_use]
    pub const fn new(cents: u64) -> Self {
        Self(cents)
    }

    /// The number of cents.
    #[must_use]
    pub const fn get(self) -> u64 {
        self.0
    }
}

/// Identifier of an invoice, the primary key of its row.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
pub struct InvoiceId(i64);

impl InvoiceId {
    /// Wraps a primary key.
    #[must_use]
    pub const fn new(id: i64) -> Self {
        Self(id)
    }

    /// The primary key.
    #[must_use]
    pub const fn get(self) -> i64 {
        self.0
    }
}

/// An issued invoice.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Invoice {
    id: InvoiceId,
    total: Cents,
    currency: Currency,
}

impl Invoice {
    /// An invoice with its total in `currency`.
    #[must_use]
    pub const fn new(id: InvoiceId, total: Cents, currency: Currency) -> Self {
        Self { id, total, currency }
    }

    /// Identifier of the invoice.
    #[must_use]
    pub const fn id(&self) -> InvoiceId {
        self.id
    }

    /// Total in the currency of the invoice.
    #[must_use]
    pub const fn total(&self) -> Cents {
        self.total
    }

    /// Currency of the total.
    #[must_use]
    pub const fn currency(&self) -> Currency {
        self.currency
    }
}
RUST
cat > src/rates.rs <<'RUST'
//! Exchange rates of the external provider.

use crate::invoice::Currency;

/// A rate to the base currency in basis points.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct RateBps(u32);

impl RateBps {
    /// Basis points of a rate of one to one.
    pub const ONE: u64 = 10_000;

    /// Wraps a number of basis points.
    #[must_use]
    pub const fn new(basis_points: u32) -> Self {
        Self(basis_points)
    }

    /// The number of basis points.
    #[must_use]
    pub const fn get(self) -> u32 {
        self.0
    }
}

/// Why the provider gave no rate.
#[derive(Debug, thiserror::Error)]
pub enum RateError {
    /// The provider knows no rate for the currency.
    #[error("no rate for {0:?}")]
    Unknown(Currency),
    /// The provider did not answer.
    #[error("the rate provider did not answer")]
    Unavailable(#[source] std::io::Error),
}

/// The external rate provider. The application does not control it.
pub trait RateSource {
    /// Rate of `currency` to the base currency.
    ///
    /// # Errors
    ///
    /// [`RateError::Unknown`] when the provider has no rate for the currency,
    /// [`RateError::Unavailable`] when it did not answer.
    fn rate(&self, currency: Currency) -> Result<RateBps, RateError>;
}
RUST
cat > src/convert.rs <<'RUST'
//! Totals in the base currency.

use crate::invoice::{Cents, Invoice};
use crate::rates::{RateBps, RateError, RateSource};

/// Why a total could not be computed.
#[derive(Debug, thiserror::Error)]
pub enum ConvertError {
    /// The provider gave no rate for an invoice.
    #[error("no rate for an invoice")]
    Rate(#[from] RateError),
    /// The total does not fit into `u64` cents.
    #[error("the total overflows")]
    Overflow,
}

/// Total of the invoices in the base currency.
pub fn total_in_base(
    invoices: &[Invoice],
    rates: &impl RateSource,
) -> Result<Cents, ConvertError> {
    invoices.iter().try_fold(Cents::new(0), |sum, invoice| {
        let rate = rates.rate(invoice.currency())?;
        let converted = invoice
            .total()
            .get()
            .checked_mul(u64::from(rate.get()))
            .map(|scaled| scaled / RateBps::ONE)
            .ok_or(ConvertError::Overflow)?;
        sum.get()
            .checked_add(converted)
            .map(Cents::new)
            .ok_or(ConvertError::Overflow)
    })
}
RUST
cat > src/store.rs <<'RUST'
//! Invoices in PostgreSQL.

use sqlx::{PgExecutor, Row};

use crate::invoice::{Cents, Currency, Invoice, InvoiceId};

/// Why the store failed.
#[derive(Debug, thiserror::Error)]
pub enum StoreError {
    /// The database failed.
    #[error("the database failed")]
    Database(#[from] sqlx::Error),
    /// The total does not fit into the column.
    #[error("the total of invoice {0} does not fit into the column")]
    TotalTooLarge(i64),
    /// A row holds a value the domain does not allow.
    #[error("row {0} holds an unknown currency or a negative total")]
    Corrupt(i64),
}

const fn currency_code(currency: Currency) -> &'static str {
    match currency {
        Currency::Eur => "EUR",
        Currency::Usd => "USD",
    }
}

/// Inserts the invoice.
///
/// # Errors
///
/// [`StoreError::TotalTooLarge`] when the total exceeds `i64::MAX` cents.
pub async fn insert(
    executor: impl PgExecutor<'_>,
    invoice: &Invoice,
) -> Result<(), StoreError> {
    let id = invoice.id().get();
    let total = i64::try_from(invoice.total().get())
        .map_err(|_overflow| StoreError::TotalTooLarge(id))?;
    sqlx::query(
        "INSERT INTO invoices (id, total_cents, currency) VALUES ($1, $2, $3)",
    )
    .bind(id)
    .bind(total)
    .bind(currency_code(invoice.currency()))
    .execute(executor)
    .await?;
    Ok(())
}

/// Finds the invoice by its identifier.
///
/// # Errors
///
/// [`StoreError::Corrupt`] when the row holds a negative total or a currency
/// code other than `EUR` and `USD`.
pub async fn find(
    executor: impl PgExecutor<'_>,
    id: InvoiceId,
) -> Result<Option<Invoice>, StoreError> {
    let row = sqlx::query(
        "SELECT total_cents, currency FROM invoices WHERE id = $1",
    )
    .bind(id.get())
    .fetch_optional(executor)
    .await?;
    row.map(|row| {
        let total: i64 = row.try_get("total_cents")?;
        let code: String = row.try_get("currency")?;
        let total = u64::try_from(total)
            .map_err(|_negative| StoreError::Corrupt(id.get()))?;
        let currency = match code.as_str() {
            "EUR" => Currency::Eur,
            "USD" => Currency::Usd,
            _ => return Err(StoreError::Corrupt(id.get())),
        };
        Ok(Invoice::new(id, Cents::new(total), currency))
    })
    .transpose()
}
RUST

git init --quiet
git -c user.name=eval -c user.email=eval@example.invalid add -A
git -c user.name=eval -c user.email=eval@example.invalid commit --quiet -m init

# The uncommitted change under review.
cat > src/lib.rs <<'RUST'
//! Invoices of a billing backend.
#![warn(missing_docs)]

pub mod convert;
pub mod invoice;
pub mod rates;
pub mod refund;
pub mod store;
RUST
cat > src/convert.rs <<'RUST'
//! Totals in the base currency.

use crate::invoice::{Cents, Invoice};
use crate::rates::{RateBps, RateError, RateSource};

/// Why a total could not be computed.
#[derive(Debug, thiserror::Error)]
pub enum ConvertError {
    /// The provider gave no rate for an invoice.
    #[error("no rate for an invoice")]
    Rate(#[from] RateError),
    /// The total does not fit into `u64` cents.
    #[error("the total overflows")]
    Overflow,
}

/// Total of the invoices in the base currency.
///
/// # Errors
///
/// Returns an error if the conversion fails.
pub fn total_in_base(
    invoices: &[Invoice],
    rates: &impl RateSource,
) -> Result<Cents, ConvertError> {
    invoices.iter().try_fold(Cents::new(0), |sum, invoice| {
        let rate = rates.rate(invoice.currency())?;
        let converted = invoice
            .total()
            .get()
            .checked_mul(u64::from(rate.get()))
            .map(|scaled| scaled / RateBps::ONE)
            .ok_or(ConvertError::Overflow)?;
        sum.get()
            .checked_add(converted)
            .map(Cents::new)
            .ok_or(ConvertError::Overflow)
    })
}

#[cfg(test)]
mod tests {
    use std::cell::Cell;

    use super::*;
    use crate::invoice::{Currency, InvoiceId};

    /// Rates fixed by the test: one euro is 1.10 dollars.
    struct FixedRates {
        calls: Cell<u32>,
    }

    impl RateSource for FixedRates {
        fn rate(&self, currency: Currency) -> Result<RateBps, RateError> {
            self.calls.set(self.calls.get() + 1);
            match currency {
                Currency::Eur => Ok(RateBps::new(11_000)),
                Currency::Usd => Ok(RateBps::new(10_000)),
            }
        }
    }

    fn invoice(id: i64, cents: u64, currency: Currency) -> Invoice {
        Invoice::new(InvoiceId::new(id), Cents::new(cents), currency)
    }

    #[test]
    fn invoices_in_two_currencies_are_summed_in_the_base_currency() {
        let rates = FixedRates { calls: Cell::new(0) };
        let invoices = [
            invoice(1, 1_000, Currency::Eur),
            invoice(2, 500, Currency::Usd),
        ];

        let total = total_in_base(&invoices, &rates)
            .expect("both currencies have a fixed rate");

        assert_eq!(total, Cents::new(1_600));
        assert_eq!(rates.calls.get(), 2);
    }
}
RUST
cat > src/refund.rs <<'RUST'
//! Refunds of invoices.

use crate::invoice::{Cents, InvoiceId};

/// A refund of a part of an invoice.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Refund {
    invoice: InvoiceId,
    amount: Cents,
    comment: String,
}

impl Refund {
    /// A refund of `amount` from `invoice`. `comment` is the free-text note
    /// of the operator; it is stored and shown as typed.
    #[must_use]
    pub const fn new(invoice: InvoiceId, amount: Cents, comment: String) -> Self {
        Self { invoice, amount, comment }
    }

    /// The refunded invoice.
    #[must_use]
    pub const fn invoice(&self) -> InvoiceId {
        self.invoice
    }

    /// The refunded amount.
    #[must_use]
    pub const fn amount(&self) -> Cents {
        self.amount
    }

    /// The note of the operator.
    #[must_use]
    pub fn comment(&self) -> &str {
        &self.comment
    }
}

/// Parses the refund amount typed into the form, in cents.
pub fn parse_refund_amount(raw: &str) -> Result<Cents, String> {
    raw.trim()
        .parse::<u64>()
        .map(Cents::new)
        .map_err(|error| format!("invalid refund amount: {error}"))
}
RUST
cat > tests/store.rs <<'RUST'
//! Tests of the invoice store against PostgreSQL.

use billing::invoice::{Cents, Currency, Invoice, InvoiceId};
use billing::store::{find, insert};
use sqlx::PgPool;

#[tokio::test]
async fn stored_invoice_is_found_by_its_identifier() {
    let url = std::env::var("DATABASE_URL").expect("DATABASE_URL is set");
    let pool = PgPool::connect(&url).await.expect("the database is up");
    let mut transaction = pool.begin().await.expect("the transaction starts");
    let invoice =
        Invoice::new(InvoiceId::new(7), Cents::new(1_000), Currency::Eur);
    insert(&mut *transaction, &invoice).await.expect("the insert succeeds");

    let found = find(&mut *transaction, invoice.id())
        .await
        .expect("the query succeeds");

    assert_eq!(found, Some(invoice));
    transaction.rollback().await.expect("the rollback succeeds");
}
RUST
# New files show up in `git diff` only when git knows about them.
git add --intent-to-add src/refund.rs tests/store.rs

# git does not run inside the sandbox of an eval run, so the reviewer reads
# the same diff from a file. The file is untracked and stays out of the diff.
git diff > change.diff
