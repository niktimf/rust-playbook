#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
exec bash "$repo/vendors/claude-code/check-eval-probes.sh" "$@"
