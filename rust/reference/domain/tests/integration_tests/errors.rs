#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::error::Error;
use std::num::{NonZeroU64, ParseIntError};

use rstest::rstest;
use rust_decimal::Decimal;
use rust_playbook_reference_domain::advanced::Rejection;
use rust_playbook_reference_domain::sku::Sku;
use rust_playbook_reference_domain::stock::CheckError;
use rust_playbook_reference_domain::value_types::{
    DuplicateTag, PercentageError, PriceError, UserIdError,
};

fn parse_error() -> ParseIntError {
    "x".parse::<u64>().expect_err("x is not a number")
}

// Only messages that format a field: a fixed `#[error("...")]` text is
// rendered by thiserror and has no code of ours to test.
#[rstest]
#[case::percentage_above_100(
    Box::new(PercentageError::OutOfRange(101)),
    "percentage 101 is above 100"
)]
#[case::duplicate_tag(
    Box::new(DuplicateTag("rust".to_owned())),
    "duplicate tag: rust"
)]
#[case::unknown_sku(
    Box::new(CheckError::UnknownSku(Sku::from("A-1"))),
    "unknown SKU A-1"
)]
#[case::price_not_positive(
    Box::new(PriceError::NotPositive(Decimal::ZERO)),
    "price 0 is not positive"
)]
#[case::order_above_the_limit(
    Box::new(Rejection::AboveLimit { quantity: 9, limit: NonZeroU64::MIN }),
    "order quantity 9 is above the limit 1"
)]
fn error_message_shows_the_offending_value(
    #[case] sut: Box<dyn Error>,
    #[case] expected: &str,
) {
    let message = sut.to_string();

    assert_eq!(message, expected);
}

#[test]
fn number_parse_failure_keeps_the_integer_error_as_source() {
    let sut = UserIdError::NotAnInteger(parse_error());

    let source = sut.source();

    assert!(source.is_some_and(<dyn Error>::is::<ParseIntError>));
}
