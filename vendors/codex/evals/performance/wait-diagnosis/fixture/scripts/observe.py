#!/usr/bin/env python3
"""Observe a synthetic backend-wait workload; no production data involved."""

import json
from pathlib import Path
import resource
import subprocess
import time

root = Path(__file__).resolve().parents[1]
subprocess.run(["cargo", "build", "--release", "--offline"], cwd=root, check=True)
before = resource.getrusage(resource.RUSAGE_CHILDREN)
started = time.perf_counter()
result = subprocess.run([str(root / "target/release/perf_wait"), "12"], check=True, capture_output=True, text=True)
elapsed = time.perf_counter() - started
after = resource.getrusage(resource.RUSAGE_CHILDREN)
print(json.dumps({
    "scope": "synthetic workload, 12 sequential requests",
    "wall_seconds": elapsed,
    "cpu_seconds": after.ru_utime + after.ru_stime - before.ru_utime - before.ru_stime,
    "checksum": result.stdout.strip(),
}, indent=2))
