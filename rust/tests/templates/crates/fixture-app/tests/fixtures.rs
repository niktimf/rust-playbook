//! Helpers in an integration test file are not covered by
//! `allow-*-in-tests`, so the file states its exception once.
#![allow(clippy::expect_used, reason = "test fixtures fail fast")]

fn fixture_port() -> u16 {
    "8080".parse().expect("literal is a valid port")
}

#[test]
fn fixture_port_is_8080() {
    assert_eq!(fixture_port(), 8080);
}
