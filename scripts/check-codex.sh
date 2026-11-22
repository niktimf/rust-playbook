#!/usr/bin/env bash
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
exec bash "$repo/vendors/codex/check-plugin.sh" "$@"
