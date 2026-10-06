use std::time::SystemTime;

use rust_playbook_reference::entities::{
    Account, AccountState, BlockReason, Role,
};
use rust_playbook_reference::value_types::{UserId, Username};

#[test]
fn active_account_can_be_blocked_with_a_reason_and_timestamp() {
    let user_id = UserId::try_from(42).expect("fixture user id is non-zero");
    let username = Username::try_new("nikita".to_owned())
        .expect("fixture name is not blank");
    let mut sut = Account::new(user_id, username, Role::User);
    let blocked_at = SystemTime::UNIX_EPOCH;

    let result =
        sut.block(BlockReason::new("manual review".to_owned()), blocked_at);

    assert_eq!(result, Ok(()));
    assert_eq!(
        sut.state(),
        &AccountState::Blocked {
            reason: BlockReason::new("manual review".to_owned()),
            blocked_at,
        }
    );
}
