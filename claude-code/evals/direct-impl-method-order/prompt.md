---
runs: 3
model: sonnet
max_turns: 30
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

Implement a token-bucket `RateLimiter` in `src/limiter.rs`. `RateLimiter::new(capacity, refill_per_second)` starts full; `try_acquire(now)` takes one token and returns whether it could; `available(now)` returns how many tokens are there; `now` is a `std::time::Instant` passed by the caller. Tokens refill continuously at `refill_per_second` and never exceed the capacity. Add unit tests. Cargo cannot build in your environment, so do not try to run it: write the code by hand.
