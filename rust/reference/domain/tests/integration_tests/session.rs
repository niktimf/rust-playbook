use std::time::{Duration, SystemTime};

use rstest::rstest;
use rust_playbook_reference_domain::entities::Session;

/// Seconds after the epoch at which the session expires, chosen for the
/// test; above zero, as the first case is one second earlier.
const DEADLINE: u64 = 60;

fn at(seconds: u64) -> SystemTime {
    SystemTime::UNIX_EPOCH + Duration::from_secs(seconds)
}

#[rstest]
#[case::before_the_deadline(DEADLINE - 1, false)]
#[case::at_the_deadline(DEADLINE, true)]
#[case::after_the_deadline(DEADLINE + 1, true)]
fn session_expires_at_its_deadline(#[case] now: u64, #[case] expected: bool) {
    let expires_at = at(DEADLINE);
    let sut = Session::new(expires_at);

    let expired = sut.is_expired_at(at(now));

    assert_eq!(expired, expected);
}
