#!/usr/bin/env bash
# Fails when a Rust source file under a `src/` directory has more code lines
# than the limit. Code lines are lines that are neither blank nor comments
# (`//`, `///`, `//!`), counted up to the first top-level `#[cfg(test)]`:
# clippy::items_after_test_module keeps the test module at the end, so tests
# do not count. A file that has to stay larger names the reason on its own
# line, anywhere in the file:
#
#     // file-size: generated lookup table
#
# Usage, from the workspace root:
#
#     bash ci/file-size.sh [limit] [root]
#
# The limit defaults to 250 code lines, the root to the current directory.
set -euo pipefail

limit=${1:-250}
root=${2:-.}
status=0

while IFS= read -r -d '' file; do
    if grep -qE '^[[:space:]]*// file-size: [^[:space:]]' "$file"; then
        continue
    fi
    lines=$(awk '
        /^#\[cfg\(test\)\]/ { exit }
        /^[[:space:]]*$/ { next }
        /^[[:space:]]*\/\// { next }
        { count++ }
        END { print count + 0 }
    ' "$file")
    if [ "$lines" -gt "$limit" ]; then
        echo "$file: $lines code lines, the limit is $limit" >&2
        status=1
    fi
done < <(find "$root" -path '*/target' -prune -o -path '*/src/*' -name '*.rs' -print0)

exit "$status"
