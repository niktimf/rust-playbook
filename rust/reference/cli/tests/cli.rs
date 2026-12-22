#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::fs;
use std::path::PathBuf;

use assert_cmd::Command;
use predicates::str::contains;
use serde_json::{Value, json};
use tempfile::TempDir;

/// Ledger file with two users in a temporary directory.
struct Ledger {
    dir: TempDir,
}

impl Ledger {
    const FILE: &str = "ledger.json";

    fn with(content: &str) -> Self {
        let dir = TempDir::new().expect("a temporary directory is created");
        fs::write(dir.path().join(Self::FILE), content)
            .expect("the ledger is written");
        Self { dir }
    }

    fn of_two_users() -> Self {
        let content = json!([
            { "user": 42, "credits": 50 },
            { "user": 7, "credits": 5 }
        ])
        .to_string();
        Self::with(&content)
    }

    fn path(&self) -> PathBuf {
        self.dir.path().join(Self::FILE)
    }

    fn content(&self) -> Value {
        let text =
            fs::read_to_string(self.path()).expect("the ledger is readable");
        serde_json::from_str(&text).expect("the ledger is valid JSON")
    }

    fn credits(&self, user: &str, amount: &str) -> Command {
        let mut command =
            Command::cargo_bin("credits").expect("the binary is built");
        command
            .args(["--user", user, "--amount", amount, "--ledger"])
            .arg(self.path());
        command
    }
}

#[test]
fn granted_request_stores_the_lower_balance() {
    let ledger = Ledger::of_two_users();

    ledger
        .credits("42", "30")
        .assert()
        .success()
        .stdout("granted 30 credits, 20 left\n");

    assert_eq!(
        ledger.content(),
        json!([
            { "user": 7, "credits": 5 },
            { "user": 42, "credits": 20 }
        ])
    );
}

#[test]
fn rejected_request_exits_with_code_1_and_keeps_the_balance() {
    let ledger = Ledger::of_two_users();
    let before = ledger.content();

    ledger
        .credits("7", "6")
        .assert()
        .code(1)
        .stdout("rejected: 6 credits requested, 5 available\n");

    assert_eq!(ledger.content(), before);
}

#[test]
fn user_missing_from_the_ledger_exits_with_code_2() {
    let ledger = Ledger::of_two_users();

    ledger.credits("99", "1").assert().code(2);
}

#[test]
fn malformed_ledger_exits_with_code_2() {
    let ledger = Ledger::with("{ not json");

    ledger.credits("42", "1").assert().code(2);
}

#[test]
fn ledger_with_a_repeated_user_names_that_user() {
    let repeated_user = 7;
    let content = json!([
        { "user": repeated_user, "credits": 5 },
        { "user": 42, "credits": 50 },
        { "user": repeated_user, "credits": 1 }
    ])
    .to_string();
    let ledger = Ledger::with(&content);

    ledger
        .credits("42", "1")
        .assert()
        .code(2)
        .stderr(contains("user 7 more than once"));
}

#[test]
fn zero_user_id_is_rejected_by_argument_parsing() {
    let ledger = Ledger::of_two_users();

    ledger
        .credits("0", "1")
        .assert()
        .code(2)
        .stderr(contains("--user"));
}
