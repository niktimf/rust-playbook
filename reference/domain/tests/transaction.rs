use std::str::FromStr;

use rust_playbook_reference_domain::transaction::{
    TransactionId, TransactionIdError, TransactionStatus,
};

#[test]
fn status_text_round_trips_through_its_screaming_name() {
    let sut = TransactionStatus::from_str("PENDING");

    assert_eq!(sut.map(|status| status.to_string()), Ok("PENDING".to_owned()));
}

#[test]
fn identifier_is_printed_back_with_leading_zeros() {
    let sut = TransactionId::from_str("TX-00000042");

    assert_eq!(sut.map(|id| id.to_string()), Ok("TX-00000042".to_owned()));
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
