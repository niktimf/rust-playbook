use std::num::{NonZeroU16, NonZeroUsize};
use std::path::{Path, PathBuf};

use thiserror::Error;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub struct WorkerCount(NonZeroUsize);

impl TryFrom<usize> for WorkerCount {
    type Error = ZeroWorkers;

    fn try_from(value: usize) -> Result<Self, Self::Error> {
        NonZeroUsize::new(value).map(Self).ok_or(ZeroWorkers)
    }
}

#[derive(Clone, Copy, Debug, Eq, Error, PartialEq)]
#[error("at least one worker is required")]
pub struct ZeroWorkers;

#[derive(Clone, Copy, Debug, Eq, PartialEq)]
pub enum ListenPort {
    Auto,
    Fixed(NonZeroU16),
}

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
