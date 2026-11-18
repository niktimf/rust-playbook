#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::error::Error;
use std::num::ParseIntError;

use rstest::rstest;
use rust_playbook_reference_domain::stock::{Sku, UnknownSku};
use rust_playbook_reference_domain::transaction::TransactionIdError;
use rust_playbook_reference_domain::value_types::{
    DuplicateTag, PercentageError, UserIdError, UsernameError, ZeroWorkers,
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
#[case::unknown_sku(Box::new(UnknownSku(Sku::from("A-1"))), "unknown SKU A-1")]
#[case::missing_transaction_prefix(
    Box::new(TransactionIdError::MissingPrefix),
    "expected the TX- prefix"
)]
#[case::wrong_transaction_length(
    Box::new(TransactionIdError::WrongLength),
    "expected eight digits"
)]
#[case::transaction_digits_not_a_number(
    Box::new(TransactionIdError::NotANumber(parse_error())),
    "digits are not a number"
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
#[case::transaction_digits_not_a_number(Box::new(
    TransactionIdError::NotANumber(parse_error())
))]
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
