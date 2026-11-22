#!/usr/bin/env python3
import runpy
from pathlib import Path


entry = Path(__file__).resolve().parents[1] / "vendors/codex/check-performance-results.py"
globals().update(runpy.run_path(entry, run_name=__name__))
