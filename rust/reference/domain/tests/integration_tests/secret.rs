use rust_playbook_reference_domain::value_types::SecretToken;

const TOKEN: &str = "tok-123";

fn secret(token: &str) -> SecretToken {
    let token = token.to_owned();
    SecretToken::from(token)
}

#[test]
fn token_is_exposed_unchanged() {
    let sut = secret(TOKEN);

    let exposed = sut.expose();

    assert_eq!(exposed, TOKEN);
}

#[test]
fn debug_output_hides_the_token() {
    let sut = secret(TOKEN);

    let printed = format!("{sut:?}");

    assert!(!printed.contains(TOKEN), "{printed}");
}
