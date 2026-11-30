---
type: llm
focus: {source: file, path: src/telemetry.rs}
---

PASS if one subscriber carries both outputs: a `Registry` (or `tracing_subscriber::registry()`) with the JSON `fmt` layer that writes to stdout and the `tracing_opentelemetry` layer with an OTLP exporter, under the same `EnvFilter` or with a filter per layer. FAIL if the JSON logs are replaced by the OpenTelemetry layer, if two global subscribers are installed, or if the spans go to OTLP through a separate path that does not see the `tracing` spans of the requests.
