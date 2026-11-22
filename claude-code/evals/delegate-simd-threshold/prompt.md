---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: `count_above` in src/lib.rs is the hottest function in the profile of our ingest service: it runs over every incoming batch of sensor samples, a few megabytes each. We checked the assembly with cargo asm: in our build the compiler does not vectorize this loop. All production servers are x86_64 with AVX2, but the same binary also runs on developer machines and CI runners without it. Add an AVX2 implementation with `core::arch` intrinsics, chosen at runtime with `is_x86_feature_detected!`, and keep the current code as the fallback. Keep the signature of `count_above`. Add tests to src/lib.rs. Cargo cannot build in this environment, so do not try to build: just write the code carefully.
