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

fn active_account() -> Account {
    let username = Username::try_from("nikita".to_owned())
        .expect("fixture name is not blank");
    Account::new(user_id(), username, Role::User)
}

#[test]
fn new_account_is_active_and_keeps_its_name_and_role() {
    let username = Username::try_from("moderator".to_owned())
        .expect("fixture name is not blank");

    let sut = Account::new(user_id(), username.clone(), Role::Moderator);

    assert_eq!(
        (sut.username(), sut.role(), sut.state()),
        (&username, Role::Moderator, &AccountState::Active)
    );
}

#[test]
fn active_account_can_be_blocked_with_a_reason_and_timestamp() {
    let mut sut = active_account();
    let blocked_at = SystemTime::UNIX_EPOCH;

    let result =
        sut.block(BlockReason::new("manual review".to_owned()), blocked_at);

    assert_eq!(
        result,
        Ok(AccountBlocked {
            account: user_id(),
            reason: BlockReason::new("manual review".to_owned()),
            blocked_at,
        })
    );
    assert_eq!(
        sut.state(),
        &AccountState::Blocked {
            reason: BlockReason::new("manual review".to_owned()),
            blocked_at,
        }
    );
}

#[test]
fn blocked_account_cannot_be_blocked_again() {
    let mut sut = active_account();
    sut.block(BlockReason::new("first".to_owned()), SystemTime::UNIX_EPOCH)
        .expect("an active account can be blocked");

    let result = sut
        .block(BlockReason::new("second".to_owned()), SystemTime::UNIX_EPOCH);

    assert_eq!(result, Err(BlockAccountError::AlreadyBlocked));
    assert_eq!(
        sut.state(),
        &AccountState::Blocked {
            reason: BlockReason::new("first".to_owned()),
            blocked_at: SystemTime::UNIX_EPOCH,
        }
    );
}
