#!/usr/bin/env bash
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
mkdir -p src migrations
cat > Cargo.toml <<'TOML'
[package]
name = "registrations"
version = "0.1.0"
edition = "2024"

[dependencies]
sqlx = { version = "0.8.6", default-features = false, features = ["runtime-tokio", "postgres", "macros", "migrate"] }
TOML
cat > migrations/0001_registrations.sql <<'SQL'
CREATE TABLE account (
    id BIGINT PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
    email TEXT NOT NULL UNIQUE
);
CREATE TABLE registration_event (
    account_id BIGINT NOT NULL REFERENCES account(id),
    kind TEXT NOT NULL
);
SQL
cat > src/lib.rs <<'RUST'
use sqlx::PgPool;

pub async fn register(pool: &PgPool, email: &str) -> sqlx::Result<i64> {
    let mut transaction = pool.begin().await?;
    let id = sqlx::query_scalar("INSERT INTO account (email) VALUES ($1) RETURNING id")
        .bind(email)
        .fetch_one(&mut *transaction)
        .await?;
    sqlx::query("INSERT INTO registration_event (account_id, kind) VALUES ($1, 'registered')")
        .bind(id)
        .execute(&mut *transaction)
        .await?;
    transaction.commit().await?;
    Ok(id)
}
RUST
