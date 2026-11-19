#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::error::Error;
use std::num::{NonZeroU64, ParseIntError};

use rstest::rstest;
use rust_decimal::Decimal;
use rust_playbook_reference_domain::advanced::{
    OverFill, Rejection, ReplayError,
};
use rust_playbook_reference_domain::entities::BlockAccountError;
use rust_playbook_reference_domain::stock::{CheckError, Sku};
use rust_playbook_reference_domain::transaction::TransactionIdError;
use rust_playbook_reference_domain::value_types::{
    DuplicateTag, PercentageError, PriceError, UserIdError, UsernameError,
    ZeroWorkers,
};

fn parse_error() -> ParseIntError {
    "x".parse::<u64>().expect_err("x is not a number")
}

#[rstest]
#[case::zero_user_id(Box::new(UserIdError::Zero), "user id must be non-zero")]
#[case::user_id_not_an_integer(
    Box::new(UserIdError::NotAnInteger(parse_error())),
    "user id must be an integer"
)]
#[case::blank_username(
    Box::new(UsernameError::Blank),
    "username must contain a non-whitespace character"
)]
#[case::zero_workers(Box::new(ZeroWorkers), "at least one worker is required")]
#[case::percentage_above_100(
    Box::new(PercentageError::OutOfRange(101)),
    "percentage 101 is above 100"
)]
#[case::percentage_overflow(
    Box::new(PercentageError::Overflow),
    "percentage addition overflowed"
)]
#[case::duplicate_tag(
    Box::new(DuplicateTag("rust".to_owned())),
    "duplicate tag: rust"
)]
#[case::unknown_sku(
    Box::new(CheckError::UnknownSku(Sku::from("A-1"))),
    "unknown SKU A-1"
)]
#[case::order_total_too_large(
    Box::new(CheckError::TotalOverflow),
    "order total is too large"
)]
#[case::price_not_positive(
    Box::new(PriceError::NotPositive(Decimal::ZERO)),
    "price 0 is not positive"
)]
#[case::account_already_blocked(
    Box::new(BlockAccountError::AlreadyBlocked),
    "account is already blocked"
)]
#[case::zero_order_quantity(
    Box::new(Rejection::ZeroQuantity),
    "order quantity must be non-zero"
)]
#[case::order_above_the_limit(
    Box::new(Rejection::AboveLimit { quantity: 9, limit: NonZeroU64::MIN }),
    "order quantity 9 is above the limit 1"
)]
#[case::fill_above_the_working_quantity(
    Box::new(OverFill),
    "fill exceeds the remaining quantity"
)]
#[case::event_not_for_this_state(
    Box::new(ReplayError::InvalidTransition),
    "event does not apply to the order state"
)]
#[case::fill_above_the_remainder(
    Box::new(ReplayError::QuantityExceedsRemainder),
    "fill exceeds the remaining quantity"
)]
#[case::missing_transaction_prefix(
    Box::new(TransactionIdError::MissingPrefix),
    "expected the TX- prefix"
)]
#[case::wrong_transaction_length(
    Box::new(TransactionIdError::WrongLength),
    "expected eight digits"
)]
#[case::transaction_id_not_digits(
    Box::new(TransactionIdError::NotDigits),
    "expected only digits after the prefix"
)]
#[case::zero_transaction_id(
    Box::new(TransactionIdError::Zero),
    "transaction id must be non-zero"
)]
fn error_message_names_the_broken_rule(
    #[case] sut: Box<dyn Error>,
    #[case] expected: &str,
) {
    let message = sut.to_string();

    assert_eq!(message, expected);
}

#[rstest]
#[case::user_id_not_an_integer(Box::new(UserIdError::NotAnInteger(
    parse_error()
)))]
fn number_parse_failure_keeps_the_integer_error_as_source(
    #[case] sut: Box<dyn Error>,
) {
    let source = sut.source();

    assert!(source.is_some_and(<dyn Error>::is::<ParseIntError>));
}

#[rstest]
#[case::zero_user_id(Box::new(UserIdError::Zero))]
#[case::zero_transaction_id(Box::new(TransactionIdError::Zero))]
#[case::duplicate_tag(Box::new(DuplicateTag("rust".to_owned())))]
fn broken_rule_has_no_source(#[case] sut: Box<dyn Error>) {
    let source = sut.source();

    assert!(source.is_none());
}
