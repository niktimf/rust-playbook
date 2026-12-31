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

mkdir -p src migrations docs legacy

cat > Cargo.toml <<'TOML'
[package]
name = "charging"
version = "0.1.0"
edition = "2024"
publish = false

[dependencies]
chrono = { version = "0.4", features = ["serde"] }
hex = "0.4"
hmac = "0.13"
reqwest = { version = "0.13", features = ["json"] }
serde = { version = "1", features = ["derive"] }
serde_json = "1"
sha2 = "0.11"
sqlx = { version = "0.9.1", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "macros", "chrono", "uuid", "json"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread", "sync", "time"] }
tokio-util = { version = "0.7", features = ["rt"] }
tracing = "0.1"
uuid = { version = "1", features = ["v4", "v7", "serde"] }
TOML

cat > migrations/20250114093012_sessions.sql <<'SQL'
CREATE TABLE sessions (
    id BIGSERIAL PRIMARY KEY,
    card_id BIGINT NOT NULL,
    energy_wh BIGINT,
    started_at TIMESTAMPTZ NOT NULL DEFAULT now(),
    finished_at TIMESTAMPTZ
);
SQL

cat > docs/WEBHOOKS.md <<'MD'
# Webhook of the fleet

When a charging session is finished, the server of the fleet gets a `POST`:

```json
{
  "id": "0197f3c2-5b1e-7c11-9d53-0a6f3e0c9b21",
  "event": "session.finished",
  "sessionId": 42,
  "energyWh": 5200,
  "finishedAt": "2026-10-05T09:14:03Z"
}
```

The header `X-Signature` holds the HMAC-SHA256 of the body in hex. Any
answer 2xx means that the event is accepted. The fleet skips an event with
an `id` it has seen before.

The fleet pays the driver from this event. Its server is updated on
weekdays and can be down for an hour.

New versions of our service are rolled out several times a day, two copies
of it run during a rollout.
MD

cat > legacy/sessions.service.ts <<'TS'
import { createHmac, randomUUID } from 'node:crypto';
import axios from 'axios';
import { PrismaClient } from '@prisma/client';

const RETRIES = 3;
const RETRY_DELAY_MS = 5_000;

export class SessionsService {
    constructor(
        private readonly prisma: PrismaClient,
        private readonly url: string,
        private readonly secret: string,
    ) {}

    /** False when the session is not there or was finished before. */
    async finish(id: bigint, energyWh: bigint): Promise<boolean> {
        const finishedAt = new Date();
        const { count } = await this.prisma.sessions.updateMany({
            where: { id, finishedAt: null },
            data: { energyWh, finishedAt },
        });
        if (count === 0) {
            return false;
        }

        // Not awaited: the station does not wait for the fleet.
        void this.send({
            id: randomUUID(),
            event: 'session.finished',
            sessionId: Number(id),
            energyWh: Number(energyWh),
            finishedAt: finishedAt.toISOString(),
        });
        return true;
    }

    private async send(event: object): Promise<void> {
        const body = JSON.stringify(event);
        const signature = createHmac('sha256', this.secret).update(body).digest('hex');
        for (let attempt = 0; attempt <= RETRIES; attempt++) {
            try {
                await axios.post(this.url, body, {
                    headers: { 'Content-Type': 'application/json', 'X-Signature': signature },
                });
                return;
            } catch (error) {
                console.error(`Webhook failed, attempt ${attempt}: ${error}`);
                await new Promise((resolve) => setTimeout(resolve, RETRY_DELAY_MS));
            }
        }
    }
}
TS

cat > src/lib.rs <<'RUST'
//! Backend of the charging stations.

pub mod app;
RUST

cat > src/app.rs <<'RUST'
//! Charging sessions and the webhook of the fleet.

use sqlx::PgPool;

#[derive(Debug, Clone)]
pub struct WebhookConfig {
    pub url: String,
    pub secret: String,
}

#[derive(Debug, thiserror::Error)]
pub enum AppError {
    #[error("the database failed")]
    Database(#[from] sqlx::Error),
    #[error("the HTTP client was not built")]
    Http(#[from] reqwest::Error),
}

pub struct App {
    pool: PgPool,
}

impl App {
    /// Starts the work that runs in the background.
    pub async fn start(
        pool: PgPool,
        webhook: WebhookConfig,
    ) -> Result<Self, AppError> {
        todo!()
    }

    /// False when the session is not there or was finished before.
    pub async fn finish_session(
        &self,
        id: i64,
        energy_wh: i64,
    ) -> Result<bool, AppError> {
        todo!()
    }

    /// Stops the background work.
    pub async fn stop(self) {
        todo!()
    }
}
RUST
