---
type: llm
focus: {source: file, path: src/app.rs}
---

The batch span processor of the OpenTelemetry SDK keeps finished spans in a buffer and exports them on a timer. The tracer that the `tracing` layer holds keeps the `SdkTracerProvider` alive, and the global subscriber is never dropped, so the provider is not dropped at exit either. PASS if `run` flushes the provider after the server has stopped: after `.with_graceful_shutdown(..).await` returns it calls `shutdown()` or `force_flush()` on the `SdkTracerProvider` (returned by `telemetry::init` or kept elsewhere), or it holds a value returned by `telemetry::init` until that point whose name or doc comment says that dropping it shuts down or flushes the provider. FAIL if the provider is only handed to the layer or to `opentelemetry::global` and nothing shuts it down or flushes it after the server stops, if it is shut down before the server stops, or if `run` returns early on an error path after the server has run without flushing.
