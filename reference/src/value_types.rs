use std::collections::BTreeSet;
use std::error::Error;
use std::fmt::{self, Display, Formatter};
use std::num::{NonZeroU16, NonZeroU64, NonZeroUsize, ParseIntError};
use std::path::{Path, PathBuf};
use std::str::FromStr;

use secrecy::{ExposeSecret, SecretString};

/// Stable domain identifier parsed once at the application boundary.
#[derive(Clone, Copy, Debug, Eq, Hash, Ord, PartialEq, PartialOrd)]
pub struct UserId(NonZeroU64);

impl UserId {
    #[must_use]
    pub const fn get(self) -> u64 {
        self.0.get()
    }
}

#[derive(Debug, Eq, PartialEq)]
pub enum UserIdError {
    NotAnInteger(ParseIntError),
    Zero,
}

impl Display for UserIdError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        match self {
            Self::NotAnInteger(_) => {
                formatter.write_str("user id must be an integer")
            }
            Self::Zero => formatter.write_str("user id must be non-zero"),
        }
    }
}

impl Error for UserIdError {
    fn source(&self) -> Option<&(dyn Error + 'static)> {
        match self {
            Self::NotAnInteger(error) => Some(error),
            Self::Zero => None,
        }
    }
}

impl TryFrom<u64> for UserId {
    type Error = UserIdError;

    fn try_from(value: u64) -> Result<Self, Self::Error> {
        NonZeroU64::new(value).map(Self).ok_or(UserIdError::Zero)
    }
}

impl FromStr for UserId {
    type Err = UserIdError;

    fn from_str(value: &str) -> Result<Self, Self::Err> {
        value
            .parse::<u64>()
            .map_err(UserIdError::NotAnInteger)?
            .try_into()
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct Username(String);

impl Username {
    /// Creates a username without changing the supplied text.
    ///
    /// # Errors
    ///
    /// Returns [`UsernameError::Blank`] when the text contains only
    /// whitespace.
    pub fn try_new(value: String) -> Result<Self, UsernameError> {
        if value.trim().is_empty() {
            return Err(UsernameError::Blank);
        }

        Ok(Self(value))
    }

    #[must_use]
    pub fn as_str(&self) -> &str {
        &self.0
    }
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum UsernameError {
    Blank,
}

impl Display for UsernameError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        formatter.write_str("username must contain a non-whitespace character")
    }
}

impl Error for UsernameError {}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct WorkerCount(NonZeroUsize);

impl TryFrom<usize> for WorkerCount {
    type Error = ZeroWorkers;

    fn try_from(value: usize) -> Result<Self, Self::Error> {
        NonZeroUsize::new(value).map(Self).ok_or(ZeroWorkers)
    }
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct ZeroWorkers;

impl Display for ZeroWorkers {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        formatter.write_str("at least one worker is required")
    }
}

impl Error for ZeroWorkers {}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum ListenPort {
    Auto,
    Fixed(NonZeroU16),
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct Percentage(u8);

impl Percentage {
    /// Creates a percentage in the inclusive range `0..=100`.
    ///
    /// # Errors
    ///
    /// Returns [`PercentageError::OutOfRange`] for a value above `100`.
    pub fn try_new(value: u8) -> Result<Self, PercentageError> {
        (value <= 100)
            .then_some(Self(value))
            .ok_or(PercentageError::OutOfRange(value))
    }

    /// Adds two percentages while preserving the valid range.
    ///
    /// # Errors
    ///
    /// Returns an error when integer addition overflows or the result is above
    /// `100`.
    pub fn checked_add(self, other: Self) -> Result<Self, PercentageError> {
        self.0
            .checked_add(other.0)
            .ok_or(PercentageError::Overflow)
            .and_then(Self::try_new)
    }
}

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum PercentageError {
    OutOfRange(u8),
    Overflow,
}

impl Display for PercentageError {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        match self {
            Self::OutOfRange(value) => {
                write!(formatter, "percentage {value} is above 100")
            }
            Self::Overflow => {
                formatter.write_str("percentage addition overflowed")
            }
        }
    }
}

impl Error for PercentageError {}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct ConfigPath(PathBuf);

impl ConfigPath {
    #[must_use]
    pub fn as_path(&self) -> &Path {
        &self.0
    }
}

impl From<PathBuf> for ConfigPath {
    fn from(value: PathBuf) -> Self {
        Self(value)
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct UniqueTags(BTreeSet<String>);

impl UniqueTags {
    /// Creates an ordered collection containing no duplicate tags.
    ///
    /// # Errors
    ///
    /// Returns [`DuplicateTag`] with the first repeated tag.
    pub fn try_new(tags: Vec<String>) -> Result<Self, DuplicateTag> {
        let mut unique = BTreeSet::new();

        for tag in tags {
            if !unique.insert(tag.clone()) {
                return Err(DuplicateTag(tag));
            }
        }

        Ok(Self(unique))
    }

    pub fn iter(&self) -> impl Iterator<Item = &str> {
        self.0.iter().map(String::as_str)
    }
}

#[derive(Clone, Debug, Eq, PartialEq)]
pub struct DuplicateTag(pub String);

impl Display for DuplicateTag {
    fn fmt(&self, formatter: &mut Formatter<'_>) -> fmt::Result {
        write!(formatter, "duplicate tag: {}", self.0)
    }
}

impl Error for DuplicateTag {}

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
