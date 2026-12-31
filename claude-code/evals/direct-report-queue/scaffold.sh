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
reqwest = "0.13"
serde = { version = "1", features = ["derive"] }
sqlx = { version = "0.9.1", default-features = false, features = ["postgres", "runtime-tokio", "migrate", "macros", "chrono"] }
thiserror = "2"
tokio = { version = "1.54", features = ["macros", "rt-multi-thread", "sync", "time"] }
tokio-util = { version = "0.7", features = ["rt"] }
tracing = "0.1"
TOML

cat > migrations/20250114093012_reports.sql <<'SQL'
CREATE TABLE reports (
    id BIGSERIAL PRIMARY KEY,
    account_id BIGINT NOT NULL,
    status TEXT NOT NULL DEFAULT 'queued'
        CHECK (status IN ('queued', 'ready', 'failed')),
    pdf BYTEA,
    requested_at TIMESTAMPTZ NOT NULL DEFAULT now()
);
SQL

cat > docs/SERVICE.md <<'MD'
# Reports

A customer asks for a report and gets it by email when it is ready. The
renderer builds a PDF in 5 to 60 seconds and takes at most four requests at
a time. It answers 503 while it restarts.

The new service has PostgreSQL 18. Redis is turned off together with the
old backend. New versions of the service are rolled out several times a
day.
MD

cat > legacy/reports.queue.ts <<'TS'
import { InjectQueue, Processor, WorkerHost } from '@nestjs/bullmq';
import { Injectable } from '@nestjs/common';
import { PrismaClient } from '@prisma/client';
import axios from 'axios';
import { Job, Queue } from 'bullmq';

interface BuildReport {
    reportId: string;
}

@Injectable()
export class ReportsService {
    constructor(
        private readonly prisma: PrismaClient,
        @InjectQueue('reports') private readonly queue: Queue<BuildReport>,
    ) {}

    async request(accountId: bigint): Promise<bigint> {
        const report = await this.prisma.reports.create({ data: { accountId } });
        await this.queue.add(
            'build',
            { reportId: report.id.toString() },
            { attempts: 8, backoff: { type: 'exponential', delay: 5_000 } },
        );
        return report.id;
    }
}

@Processor('reports', { concurrency: 4 })
export class ReportsProcessor extends WorkerHost {
    constructor(
        private readonly prisma: PrismaClient,
        private readonly rendererUrl: string,
    ) {
        super();
    }

    async process(job: Job<BuildReport>): Promise<void> {
        const id = BigInt(job.data.reportId);
        try {
            const { data } = await axios.post(`${this.rendererUrl}/reports/${id}`, null, {
                responseType: 'arraybuffer',
                timeout: 90_000,
            });
            await this.prisma.reports.update({
                where: { id },
                data: { status: 'ready', pdf: Buffer.from(data) },
            });
        } catch (error) {
            if (job.attemptsMade + 1 >= (job.opts.attempts ?? 1)) {
                await this.prisma.reports.update({ where: { id }, data: { status: 'failed' } });
            }
            throw error;
        }
    }
}
TS

cat > src/lib.rs <<'RUST'
//! Backend of the charging stations.

pub mod reports;
RUST

cat > src/reports.rs <<'RUST'
//! Reports built in the background.

use sqlx::PgPool;

#[derive(Debug, thiserror::Error)]
pub enum ReportsError {
    #[error("the database failed")]
    Database(#[from] sqlx::Error),
    #[error("the HTTP client was not built")]
    Http(#[from] reqwest::Error),
}

pub struct Reports {
    pool: PgPool,
}

impl Reports {
    /// Starts the work that runs in the background.
    pub async fn start(
        pool: PgPool,
        renderer_url: String,
    ) -> Result<Self, ReportsError> {
        todo!()
    }

    /// Queues a report and returns its id.
    pub async fn request(&self, account_id: i64) -> Result<i64, ReportsError> {
        todo!()
    }

    /// Stops the background work.
    pub async fn stop(self) {
        todo!()
    }
}
RUST
