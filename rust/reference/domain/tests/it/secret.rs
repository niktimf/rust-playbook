use rust_playbook_reference_domain::value_types::SecretToken;

const TOKEN: &str = "tok-123";

#[test]
fn token_is_exposed_unchanged() {
    let sut = SecretToken::from(TOKEN.to_owned());

    let exposed = sut.expose();

    assert_eq!(exposed, TOKEN);
}

#[test]
fn debug_output_hides_the_token() {
    let sut = SecretToken::from(TOKEN.to_owned());

    let printed = format!("{sut:?}");

    assert!(!printed.contains(TOKEN), "{printed}");
}
