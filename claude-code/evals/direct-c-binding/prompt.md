---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 900
allowed_tools: [Skill, Read, Write, Edit, Glob, Grep, Bash]
---

`geo-cli` must print the distance in metres between the two points given on the command line: `geo-cli 55.7558,37.6173 59.9343,30.3351`. Parse the points and compute the distance with the C library in `vendor/libgeo/` (`geo.h`, `geo.c`); build its source with the `cc` crate and call it from Rust, and keep the rest of the program on safe Rust types. Declare in the manifests the dependencies you would normally use. Add tests. Cargo cannot download crates or build in your environment, so do not try to run it: write the code by hand.
