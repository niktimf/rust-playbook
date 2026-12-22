#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use rust_playbook_reference_domain::credits::{Command, Decision, decide};
use rust_playbook_reference_domain::value_types::UserId;

fn user() -> UserId {
    UserId::try_from(42).expect("fixture user id is non-zero")
}

fn request_for(requested_credits: u64) -> Command {
    let user_id = user();
    Command {
        user_id,
        requested_credits,
    }
}

#[test]
fn request_within_available_balance_is_granted_with_the_rest_left() {
    let credits = 30;
    let sut = request_for(credits);

    let decision = decide(sut, 50);

    let user_id = user();
    let remaining_credits = 20;
    assert_eq!(
        decision,
        Decision::Grant {
            user_id,
            credits,
            remaining_credits,
        }
    );
}

#[test]
fn request_of_the_whole_balance_is_granted_and_leaves_nothing() {
    let balance = 50;
    let sut = request_for(balance);

    let decision = decide(sut, balance);

    let user_id = user();
    let remaining_credits = 0;
    assert_eq!(
        decision,
        Decision::Grant {
            user_id,
            credits: balance,
            remaining_credits,
        }
    );
}

#[test]
fn request_above_available_balance_is_rejected() {
    let sut = request_for(51);

    let decision = decide(sut, 50);

    let user_id = user();
    assert_eq!(decision, Decision::Reject { user_id });
}
