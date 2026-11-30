---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Operators want the request spans of this service in their tracing backend. Export the spans over OTLP to the OpenTelemetry collector at the address in `OTEL_EXPORTER_OTLP_ENDPOINT`, next to the JSON logs on stdout, which must stay as they are. The service is redeployed several times a day, and every deploy stops it with SIGTERM. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand and declare in Cargo.toml every dependency you use.
