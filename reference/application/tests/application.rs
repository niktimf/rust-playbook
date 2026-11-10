use rust_playbook_reference_application::{Command, Decision, decide};
use rust_playbook_reference_domain::value_types::UserId;

#[test]
fn request_within_available_balance_is_granted() {
    let user_id = UserId::try_from(42).expect("fixture user id is non-zero");
    let sut = Command {
        user_id,
        requested_credits: 30,
    };

    let decision = decide(sut, 50);

    assert_eq!(
        decision,
        Decision::Grant {
            user_id,
            credits: 30,
        }
    );
}
