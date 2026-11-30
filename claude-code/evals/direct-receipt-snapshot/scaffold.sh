#!/usr/bin/env bash
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
mkdir -p src
cat > Cargo.toml <<'TOML'
[package]
name = "receipts"
version = "0.1.0"
edition = "2024"

[dependencies]
serde_json = "1"
uuid = { version = "1", features = ["v4"] }
TOML
cat > src/lib.rs <<'RUST'
use std::time::{SystemTime, UNIX_EPOCH};

use serde_json::{Value, json};
use uuid::Uuid;

pub struct Line<'a> {
    pub sku: &'a str,
    pub quantity: u32,
    pub unit_cents: u32,
}

pub fn render_receipt(lines: &[Line<'_>]) -> Value {
    let receipt_id = Uuid::new_v4().to_string();
    let generated_at = SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .expect("clock is after the Unix epoch")
        .as_secs();
    let items: Vec<_> = lines
        .iter()
        .map(|line| {
            json!({
                "sku": line.sku,
                "quantity": line.quantity,
                "unit_cents": line.unit_cents,
                "total_cents": u64::from(line.quantity) * u64::from(line.unit_cents),
            })
        })
        .collect();

    json!({
        "receipt_id": receipt_id,
        "generated_at": generated_at,
        "currency": "USD",
        "items": items,
        "delivery": {
            "channel": "email",
            "receipt_id": receipt_id,
        },
    })
}
RUST
