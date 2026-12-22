use std::str::FromStr;

use rust_playbook_reference_domain::value_types::{Username, UsernameError};

#[test]
fn name_of_spaces_is_rejected_as_blank() {
    let sut = Username::from_str("   ");

    assert_eq!(sut, Err(UsernameError::Blank));
}

#[test]
fn name_keeps_its_text_unchanged() {
    let text = " nikita ";

    let sut = Username::from_str(text);

    assert_eq!(sut.as_ref().map(Username::as_str), Ok(text));
}
