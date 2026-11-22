---
runs: 3
model: sonnet
max_turns: 50
timeout_seconds: 1500
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

We are moving this service into a `FROM scratch` container image. Build it as a fully static binary for the `x86_64-unknown-linux-musl` target: add a multi-stage Dockerfile and whatever the project needs for that build, and describe the build in DEPLOY.md. Cargo cannot download crates or build in your environment, so do not try to build: write the files by hand and declare in Cargo.toml any dependency you add.
