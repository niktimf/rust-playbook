use std::str::FromStr;

use rust_playbook_reference_domain::transaction::{
    TransactionId, TransactionIdError, TransactionStatus,
};

#[test]
fn status_text_round_trips_through_its_screaming_name() {
    let sut = TransactionStatus::from_str("PENDING")
        .expect("fixture status is known");

    let result = sut.to_string();

    assert_eq!(result, "PENDING");
}

#[test]
fn identifier_is_printed_back_with_leading_zeros() {
    let sut =
        TransactionId::from_str("TX-00000042").expect("fixture id is valid");

    let result = sut.to_string();

    assert_eq!(result, "TX-00000042");
}

#[test]
fn identifier_with_a_sign_before_the_digits_is_rejected() {
    let sut = TransactionId::from_str("TX-+1234567");

    assert_eq!(sut, Err(TransactionIdError::NotDigits));
}

#[test]
fn identifier_of_zeros_is_rejected() {
    let sut = TransactionId::from_str("TX-00000000");

    assert_eq!(sut, Err(TransactionIdError::Zero));
}
