use std::time::SystemTime;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Session {
    expires_at: SystemTime,
}

impl Session {
    #[must_use]
    pub const fn new(expires_at: SystemTime) -> Self {
        Self { expires_at }
    }

    #[must_use]
    pub fn is_expired_at(self, now: SystemTime) -> bool {
        now >= self.expires_at
    }
}
