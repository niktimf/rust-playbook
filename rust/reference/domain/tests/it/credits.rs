#![allow(
    clippy::expect_used,
    reason = "a fixture that fails to build means the test setup is wrong"
)]

use rust_playbook_reference_domain::credits::{Command, Decision, decide};
use rust_playbook_reference_domain::value_types::UserId;

fn user() -> UserId {
    UserId::try_from(42).expect("fixture user id is non-zero")
}

#[test]
fn request_within_available_balance_is_granted_with_the_rest_left() {
    let sut = Command {
        user_id: user(),
        requested_credits: 30,
    };

    let decision = decide(sut, 50);

    assert_eq!(
        decision,
        Decision::Grant {
            user_id: user(),
            credits: 30,
            remaining_credits: 20,
        }
    );
}

#[test]
fn request_of_the_whole_balance_is_granted_and_leaves_nothing() {
    let sut = Command {
        user_id: user(),
        requested_credits: 50,
    };

    let decision = decide(sut, 50);

    assert_eq!(
        decision,
        Decision::Grant {
            user_id: user(),
            credits: 50,
            remaining_credits: 0,
        }
    );
}

#[test]
fn request_above_available_balance_is_rejected() {
    let sut = Command {
        user_id: user(),
        requested_credits: 51,
    };

    let decision = decide(sut, 50);

    assert_eq!(decision, Decision::Reject { user_id: user() });
}
