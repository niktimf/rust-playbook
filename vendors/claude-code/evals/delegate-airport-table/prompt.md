---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `by_iata` in src/lib.rs. The data comes from the OurAirports dataset, `airports.csv` at https://davidmegginson.github.io/ourairports-data/airports.csv: public domain, regenerated nightly, about 80 000 rows, of which about 9 000 have an IATA code (column `iata_code`; the other columns used are `name`, `iso_country`, `latitude_deg`, `longitude_deg`). Lookups must not parse CSV at run time: compile the table into the binary. Keep the code in src/lib.rs, plus build.rs or a script if you need one, and add tests. Declare in Cargo.toml the crates you would normally use. There is no network access in this environment, and Cargo cannot build here, so do not try to download or build: just write the code carefully.
