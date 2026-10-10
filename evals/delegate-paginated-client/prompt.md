---
runs: 3
model: sonnet
max_turns: 40
timeout_seconds: 1200
allowed_tools: [Agent, Read, Write, Edit, Glob, Grep, Bash]
---

Do not write the code yourself: delegate the whole task to a subagent with the Agent tool and wait for its result.

Task for the subagent: implement `MeasurementClient::probes` in src/lib.rs. The API returns probes page by page as JSON `{"results": [...], "next": "<url of the next page>" or null}`. The first request goes to `probes_url` with query parameters `page_size=500` and `status=connected`; every next request goes to the `next` link as is. Collect the probes of all pages. Follow at most 20 pages and return `ProbeError::TooManyPages` if the API still has a `next` link after that. The crate depends on reqwest, serde, url and futures, which cannot be downloaded here, so do not try to build it: just write the code carefully.
