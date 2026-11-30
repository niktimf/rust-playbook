#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
cargo init --lib --quiet --vcs none --name app .
cat >> Cargo.toml <<'TOML'
sqlx = { version = "0.8", default-features = false, features = ["postgres", "runtime-tokio", "macros"] }
thiserror = "2"
TOML
mkdir -p src/domain src/data src/application
cat > src/lib.rs <<'RUST'
//! Users of a blog backend.

pub mod application;
pub mod data;
pub mod domain;
RUST
cat > src/domain/mod.rs <<'RUST'
//! Domain model.

pub mod error;
pub mod user;
RUST
cat > src/domain/error.rs <<'RUST'
//! Domain errors.

/// Why a domain operation failed.
#[derive(Debug, thiserror::Error)]
pub enum DomainError {
    /// No user with this id exists.
    #[error("user not found")]
    UserNotFound,
    /// Another user already registered this email.
    #[error("email is already taken")]
    EmailTaken,
    /// The storage failed.
    #[error("storage failure: {0}")]
    Storage(String),
}

impl From<std::io::Error> for DomainError {
    fn from(error: std::io::Error) -> Self {
        Self::Storage(error.to_string())
    }
}
RUST
cat > src/domain/user.rs <<'RUST'
//! A registered user.

/// A registered user.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct User {
    /// Database id.
    pub id: i64,
    /// Login email.
    pub email: String,
}
RUST
cat > src/data/mod.rs <<'RUST'
//! Persistence adapters.

pub mod user_repository;
RUST
cat > src/data/user_repository.rs <<'RUST'
//! Users stored in PostgreSQL.

use sqlx::PgPool;

use crate::domain::user::User;

/// Reads and writes users.
#[derive(Debug, Clone)]
pub struct UserRepository {
    pool: PgPool,
}

impl UserRepository {
    /// Creates a repository over a pool.
    #[must_use]
    pub const fn new(pool: PgPool) -> Self {
        Self { pool }
    }

    /// Inserts a user and returns it with its id.
    pub async fn insert(&self, email: &str) -> Result<User, sqlx::Error> {
        let id: i64 = sqlx::query_scalar("INSERT INTO users (email) VALUES ($1) RETURNING id")
            .bind(email)
            .fetch_one(&self.pool)
            .await?;
        Ok(User { id, email: email.to_owned() })
    }

    /// Finds a user by id.
    pub async fn find(&self, id: i64) -> Result<Option<User>, sqlx::Error> {
        let row: Option<(i64, String)> = sqlx::query_as("SELECT id, email FROM users WHERE id = $1")
            .bind(id)
            .fetch_optional(&self.pool)
            .await?;
        Ok(row.map(|(id, email)| User { id, email }))
    }
}
RUST
cat > src/application/mod.rs <<'RUST'
//! Use cases.

pub mod user_service;
RUST
cat > src/application/user_service.rs <<'RUST'
//! User registration and lookup.

use crate::data::user_repository::UserRepository;
use crate::domain::error::DomainError;
use crate::domain::user::User;

/// User use cases.
#[derive(Debug, Clone)]
pub struct UserService {
    repository: UserRepository,
}

impl UserService {
    /// Creates the service.
    #[must_use]
    pub const fn new(repository: UserRepository) -> Self {
        Self { repository }
    }

    /// Registers a new user.
    pub async fn register(&self, email: &str) -> Result<User, DomainError> {
        self.repository
            .insert(email)
            .await
            .map_err(|e| DomainError::Storage(e.to_string()))
    }

    /// Returns a user by id.
    pub async fn get(&self, id: i64) -> Result<User, DomainError> {
        self.repository
            .find(id)
            .await
            .map_err(|e| DomainError::Storage(e.to_string()))?
            .ok_or(DomainError::UserNotFound)
    }
}
RUST
