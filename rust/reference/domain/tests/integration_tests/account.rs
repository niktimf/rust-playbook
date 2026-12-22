#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use std::time::SystemTime;

use rust_playbook_reference_domain::entities::{
    Account, AccountBlocked, AccountState, BlockAccountError, BlockReason, Role,
};
use rust_playbook_reference_domain::value_types::{UserId, Username};

fn user_id() -> UserId {
    UserId::try_from(42).expect("fixture user id is non-zero")
}

fn username(name: &str) -> Username {
    name.parse().expect("fixture name is not blank")
}

fn active_account() -> Account {
    let id = user_id();
    let username = username("nikita");
    Account::new(id, username, Role::User)
}

fn reason(text: &str) -> BlockReason {
    let text = text.to_owned();
    BlockReason::new(text)
}

fn blocked_state(text: &str, blocked_at: SystemTime) -> AccountState {
    let reason = reason(text);
    AccountState::Blocked { reason, blocked_at }
}

#[test]
fn new_account_is_active_and_keeps_its_name_and_role() {
    let id = user_id();
    let username_text = "moderator";
    let name = username(username_text);
    let role = Role::Moderator;

    let sut = Account::new(id, name, role);

    assert_eq!(sut.username(), &username(username_text));
    assert_eq!(sut.role(), role);
    assert_eq!(sut.state(), &AccountState::Active);
}

#[test]
fn active_account_can_be_blocked_with_a_reason_and_timestamp() {
    let mut sut = active_account();
    let reason_text = "manual review";
    let blocked_at = SystemTime::UNIX_EPOCH;

    let result = sut.block(reason(reason_text), blocked_at);

    let account = user_id();
    let reason = reason(reason_text);
    assert_eq!(
        result,
        Ok(AccountBlocked {
            account,
            reason,
            blocked_at,
        })
    );
    assert_eq!(sut.state(), &blocked_state(reason_text, blocked_at));
}

#[test]
fn blocked_account_cannot_be_blocked_again() {
    let mut sut = active_account();
    let first_reason = "first";
    let blocked_at = SystemTime::UNIX_EPOCH;
    sut.block(reason(first_reason), blocked_at)
        .expect("an active account can be blocked");

    let result = sut.block(reason("second"), blocked_at);

    assert_eq!(result, Err(BlockAccountError::AlreadyBlocked));
    assert_eq!(sut.state(), &blocked_state(first_reason, blocked_at));
}
