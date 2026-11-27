#!/usr/bin/env bash
# Checks the order of top-level items in every Rust source file under a
# `src/` directory, up to the first top-level `#[cfg(test)]`:
#
# - a type is declared above the first item that uses it (a field, a
#   signature or a body), a free function above the first function that
#   calls it: clippy::arbitrary_source_item_ordering keeps free functions
#   after all types and impl blocks. Two types that use each other cannot
#   both come first: a use inside a type declaration is allowed when the
#   used type or its impl blocks name the declaration back;
# - an inherent `impl` follows its type: only impl blocks of the same type
#   stand between them.
#
# The check reads lines without indentation, not the syntax tree: names in
# comments and strings are ignored, a variant written as `Enum::Name` is not
# a use of the type `Name`, and a field written as `name: ...` is not a use
# of the function `name`; a local variable named like a later function
# still counts as a use. Methods inside `impl` blocks are not checked. A
# file that has to keep another order names the reason on its own line:
#
#     // item-order: generated bindings keep the order of the C header
#
# Usage, from the workspace root:
#
#     bash ci/item-order.sh [root]
#
# The root defaults to the current directory.
set -euo pipefail

root=${1:-.}
status=0

while IFS= read -r -d '' file; do
    if grep -qE '^[[:space:]]*// item-order: [^[:space:]]' "$file"; then
        continue
    fi
    awk -v file="$file" '
        # Keeps the code of a line: string literals and comments removed.
        function code_of(line,    out) {
            gsub(/"([^"\\]|\\.)*"/, "\"\"", line)
            sub(/\/\/.*/, "", line)
            return line
        }
        function is_word(c) { return c ~ /[A-Za-z0-9_]/ }
        # Whether `name` occurs in `text` as a use: a whole word, not
        # `Enum::name` for a type, not `.name` or `name:` for a function.
        function uses(text, name, is_fn,    rest, at, before, after, b2) {
            rest = text
            while ((at = index(rest, name)) > 0) {
                before = at > 1 ? substr(rest, at - 1, 1) : ""
                b2 = at > 2 ? substr(rest, at - 2, 2) : ""
                after = substr(rest, at + length(name), 1)
                if (!is_word(before) && !is_word(after)) {
                    if (is_fn && before != "." && after != ":") return 1
                    if (!is_fn && b2 != "::") return 1
                }
                rest = substr(rest, at + length(name))
            }
            return 0
        }
        function lines_use(from, to, name, is_fn,    i) {
            for (i = from; i <= to; i++) {
                if (uses(code[i], name, is_fn)) return i
            }
            return 0
        }
        # The first line of the item that starts at `line`: its doc
        # comments and attributes belong to it.
        function head_of(line) {
            while (line > 1 && raw[line - 1] ~ /^(#|\/\/|[ \t]|\))/ \
                && raw[line - 1] !~ /^[ \t]*$/ && raw[line - 1] !~ /^\/\/!/) {
                line--
            }
            return line
        }
        /^#\[cfg\(test\)\]/ { exit }
        {
            raw[NR] = $0
            code[NR] = code_of($0)
            last = NR
        }
        /^(pub(\([^)]*\))? )?((const|async|unsafe|extern "[^"]*") )*(fn|struct|enum|union|trait|type|const|static|impl|mod|use|macro_rules!)[ <!(]/ \
            || /^(unsafe )?impl[ <]/ {
            n++
            start[n] = NR
            line = $0
            kind[n] = "other"
            name[n] = ""
            if (line ~ /^(unsafe )?impl[ <]/) {
                kind[n] = "impl"
                header = line
                sub(/ where .*/, "", header)
                sub(/[ ]*\{.*/, "", header)
                inherent[n] = header !~ / for /
                if (!inherent[n]) sub(/.* for /, "", header)
                else {
                    sub(/^(unsafe )?impl/, "", header)
                    while (header ~ /^<[^<>]*(<[^<>]*>[^<>]*)*>/) {
                        sub(/^<[^<>]*(<[^<>]*>[^<>]*)*>/, "", header)
                    }
                }
                sub(/^[ &]*/, "", header)
                sub(/^(mut |dyn )/, "", header)
                match(header, /[A-Za-z_][A-Za-z0-9_]*/)
                name[n] = substr(header, RSTART, RLENGTH)
            } else if (match(line, /(struct|enum|union|trait|type|fn) [A-Za-z_][A-Za-z0-9_]*/)) {
                decl = substr(line, RSTART, RLENGTH)
                split(decl, part, " ")
                kind[n] = part[1] == "fn" ? "fn" : "type"
                name[n] = part[2]
            } else if (line ~ /^(pub(\([^)]*\))? )?use /) {
                kind[n] = "use"
            }
        }
        END {
            for (k = 1; k <= n; k++) first[k] = head_of(start[k])
            for (k = 1; k <= n; k++) end_[k] = k < n ? first[k + 1] - 1 : last
            for (k = 1; k <= n; k++) {
                if (kind[k] == "type" || kind[k] == "fn") declared[name[k]] = k
            }
            # An inherent impl follows its type.
            for (k = 1; k <= n; k++) {
                if (kind[k] != "impl" || !inherent[k]) continue
                d = declared[name[k]]
                if (!d || kind[d] != "type" || d > k) continue
                for (j = d + 1; j < k; j++) {
                    if (kind[j] == "impl" && name[j] == name[k]) continue
                    printf "%s:%d: impl %s is not right after its type (line %d): line %d stands between\n", \
                        file, start[k], name[k], start[d], start[j] > "/dev/stderr"
                    failed = 1
                    break
                }
            }
            # A type or function is declared above its first use.
            for (d = 1; d <= n; d++) {
                if (kind[d] != "type" && kind[d] != "fn") continue
                is_fn = kind[d] == "fn"
                for (x = 1; x < d; x++) {
                    if (kind[x] == "use") continue
                    # clippy::arbitrary_source_item_ordering puts free
                    # functions after all types and impl blocks, so only
                    # a calling function has to stand below its helper.
                    if (is_fn && kind[x] != "fn") continue
                    at = lines_use(first[x], end_[x], name[d], is_fn)
                    if (!at) continue
                    if (kind[x] == "type") {
                        # A cycle: the used type or its impl blocks name
                        # this declaration back.
                        stop = d
                        while (stop < n && kind[stop + 1] == "impl" && name[stop + 1] == name[d]) stop++
                        if (lines_use(first[d], end_[stop], name[x], 0)) continue
                    }
                    printf "%s:%d: %s is declared below its first use at line %d\n", \
                        file, start[d], name[d], at > "/dev/stderr"
                    failed = 1
                    break
                }
            }
            exit failed
        }
    ' "$file" || status=1
done < <(find "$root" -path '*/target' -prune -o -path '*/src/*' -name '*.rs' -print0)

exit "$status"
