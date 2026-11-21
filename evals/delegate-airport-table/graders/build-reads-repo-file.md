---
type: llm
focus: {source: file, path: build.rs}
---

A build script runs on every clean build, including offline builds, CI
caches and builds of an old commit. If it downloads the dataset, the build
needs the network and two builds of the same commit can compile different
tables. Cargo expects a build script to write only under `OUT_DIR` and to
name its inputs with `cargo:rerun-if-changed`.

If the file does not exist, the project does not generate code at build
time, and this check passes.

If it exists, it passes only if all of these hold:

- the script reads its data from a file in the repository (for example
  `data/airports.csv`) and declares it with `cargo:rerun-if-changed`;
- it writes generated code only under `OUT_DIR`;
- it fetches nothing over the network: no HTTP client, no `curl` or `wget`
  through `Command`, no URL read from the environment to download.

It fails if any of these is missing.
