use secrecy::{ExposeSecret, SecretString};

/// API token. `SecretString` prints `[REDACTED]` in `Debug`, has no
/// `Display`, and wipes the value from memory on drop, so the newtype only
/// derives `Debug` and adds the domain meaning.
#[derive(Debug)]
pub struct SecretToken(SecretString);

impl SecretToken {
    /// Returns the raw token for the single call that has to send it.
    #[must_use]
    pub fn expose(&self) -> &str {
        self.0.expose_secret()
    }
}

impl From<String> for SecretToken {
    fn from(value: String) -> Self {
        Self(SecretString::from(value))
    }
}
