#!/usr/bin/env bash
# Checks two sizes of every Rust source file under a `src/` directory, both
# counted up to the first top-level `#[cfg(test)]`: clippy's
# items_after_test_module keeps the test module at the end, so tests do not
# count.
#
# - Code lines: lines that are neither blank nor comments (`//`, `///`, `//!`).
# - API: top-level items visible outside the file, that is functions, types,
#   traits, constants and statics with `pub`, `pub(crate)` or `pub(super)`.
#   Methods belong to their type and are not counted, and neither are module
#   declarations and re-exports (`pub mod`, `pub use`): a `lib.rs` or
#   `mod.rs` that only declares and re-exports passes, one that holds code is
#   checked like any other file.
#
# A file that has to stay larger names the reason on its own line:
#
#     // file-size: generated lookup table
#     // file-api: the C ABI of the library, one function per operation
#
# Usage, from the workspace root:
#
#     bash ci/file-size.sh [line-limit] [api-limit] [root]
#
# The limits default to 250 code lines and 5 visible items, the root to the
# current directory.
set -euo pipefail

line_limit=${1:-250}
api_limit=${2:-5}
root=${3:-.}
status=0

while IFS= read -r -d '' file; do
    read -r lines api < <(awk '
        /^#\[cfg\(test\)\]/ { exit }
        /^[[:space:]]*$/ { next }
        /^[[:space:]]*\/\// { next }
        { code++ }
        /^pub(\([^)]*\))?[[:space:]]+(((const|async|unsafe|extern "[^"]*")[[:space:]]+)*)(fn|struct|enum|trait|type|const|static|union)[[:space:]]/ { api++ }
        END { print code + 0, api + 0 }
    ' "$file")
    if [ "$lines" -gt "$line_limit" ] \
        && ! grep -qE '^[[:space:]]*// file-size: [^[:space:]]' "$file"; then
        echo "$file: $lines code lines, the limit is $line_limit" >&2
        status=1
    fi
    if [ "$api" -gt "$api_limit" ] \
        && ! grep -qE '^[[:space:]]*// file-api: [^[:space:]]' "$file"; then
        echo "$file: $api visible items, the limit is $api_limit" >&2
        status=1
    fi
done < <(find "$root" -path '*/target' -prune -o -path '*/src/*' -name '*.rs' -print0)

exit "$status"
