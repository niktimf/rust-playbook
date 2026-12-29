#!/usr/bin/env bash
# Eval runs get an isolated HOME, where rustup finds no toolchain. Link the
# user's real rustup and cargo homes into it.
set -euo pipefail
# macOS has no getent; getpwuid in perl reads the user database on Linux
# and macOS alike.
real_home=$(perl -e 'print +(getpwuid $<)[7]')
for dir in .rustup .cargo; do
    [ -e "$HOME/$dir" ] || ln -s "$real_home/$dir" "$HOME/$dir"
done
# The project sets `hooks = true`; the checks also need the switch of the user.
mkdir -p "$HOME/.local/state/rust-playbook"
touch "$HOME/.local/state/rust-playbook/checks-enabled"

# A library domain written earlier with the playbook: a workspace with a
# domain crate, the template lints and the ci/ scripts. Clippy, the tests,
# rustfmt and both ci/ scripts pass on it.

cat > .gitignore <<'FILE_0_END'
/target
FILE_0_END

cat > Cargo.toml <<'FILE_1_END'
[package]
name = "library"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[workspace]
members = [".", "domain"]
resolver = "3"

[workspace.dependencies]
# Calendar dates only: `default-features = false` leaves out the clock, so
# the core cannot read the time by accident.
chrono = { version = "0.4", default-features = false }
thiserror = "2"
assert2 = "0.4"

[workspace.package]
# Application crates are not published. cargo-deny relies on this to skip
# license checks and versionless path dependencies of workspace crates.
publish = false

[workspace.metadata.rust-playbook]
# The rust-playbook hook runs cargo fmt, clippy and the tests before an agent
# finishes. These checks execute build scripts, procedural macros and tests of
# the workspace, so the hook runs them only where this key is set.
hooks = true

[workspace.lints.rust]
unsafe_code = "forbid"
unsafe_op_in_unsafe_fn = "warn"
missing_debug_implementations = "warn"
# Imports and paths: no import that the prelude or another import already
# brings, no full path to a name that is imported, no cast to the type the
# value already has, and a visible `'_` where a type path borrows.
redundant_imports = "warn"
unused_qualifications = "warn"
trivial_casts = "warn"
elided_lifetimes_in_paths = "warn"
# `pub` marks only what leaves the crate; what other files of the crate use
# is `pub(crate)`. Reading a file then shows its API to the crate and to
# other crates apart.
unreachable_pub = "warn"

[workspace.lints.clippy]
pedantic = { level = "warn", priority = -1 }
nursery = { level = "warn", priority = -1 }
# The opposite of `unreachable_pub` (rust lints above): it asks for `pub`
# instead of `pub(crate)` inside a private module.
redundant_pub_crate = "allow"
cognitive_complexity = "warn"
# `#[must_use]` belongs on library APIs, not on every application function.
must_use_candidate = "allow"
# `# Errors` on every public fallible function turns into boilerplate in
# applications; the error enum documents its variants, and a function
# documents conditions the type does not show (rust-application-architecture,
# card "Документация").
missing_errors_doc = "allow"

# Panic paths. clippy.toml exempts tests. A panic that guards a local
# invariant is marked `#[expect(clippy::expect_used, reason = "...")]` with
# the reason the branch cannot happen.
unwrap_used = "warn"
expect_used = "warn"
panic = "warn"
panic_in_result_fn = "warn"
todo = "warn"
unimplemented = "warn"
unreachable = "warn"
dbg_macro = "warn"

# Errors are handled or propagated with their source, never dropped.
map_err_ignore = "warn"
let_underscore_must_use = "warn"
unused_result_ok = "warn"

# `println!` panics when stdout is closed, for example in `cli | head`. CLI
# output goes through `writeln!` and returns the error; backends log through
# `tracing`. The exit code is set only in `main`.
print_stdout = "warn"
print_stderr = "warn"
exit = "warn"

# Test names describe behaviour; a negative test checks the error.
redundant_test_prefix = "warn"
assertions_on_result_states = "warn"

# A type with an invariant keeps all fields private; a DTO opens all of them.
partial_pub_fields = "warn"
# `Arc::clone(&x)` separates a reference count increment from a deep copy.
clone_on_ref_ptr = "warn"

# Every lint exception explains itself.
allow_attributes_without_reason = "warn"

# One module layout: `foo/mod.rs`, not `foo.rs` next to `foo/`.
self_named_module_files = "warn"

# Items of a module go in groups: modules, `use`, constants, types with
# their `impl` blocks, free functions. A helper function between a type
# and its `impl` breaks the order. clippy.toml limits the lint to modules,
# so fields, variants and methods keep their meaningful order.
arbitrary_source_item_ordering = "warn"
# One inherent `impl` per type, so its methods are found in one place.
# Typestate impls of a generic type (`impl Order<Draft>`) are separate
# types for the lint and stay allowed.
multiple_inherent_impl = "warn"

# A new variant of an own enum must not slip into `_ =>` unnoticed.
wildcard_enum_match_arm = "warn"
# A name reused for an unrelated value reads as the old one.
shadow_unrelated = "warn"
# An inherent and a trait method of one name make the call ambiguous.
same_name_method = "warn"
# Hash maps and sets iterate in an order that differs between runs.
iter_over_hash_type = "warn"
# A loop without an exit in a function that returns a value, such as a
# background task without cancellation.
infinite_loop = "warn"
# A mutex around a bool or an integer where an atomic is enough.
mutex_atomic = "warn"
mutex_integer = "warn"
# `let _ = expr` names the type of what it drops.
let_underscore_untyped = "warn"
# Mistakes the compiler accepts: comparing floats with `==`, a float
# literal the type cannot hold, a skipped `Drop`, `Rc<Mutex<T>>`,
# `create_dir` that fails without the parent, `is_file` that is false for
# symlinks and devices.
float_cmp_const = "warn"
lossy_float_literal = "warn"
mem_forget = "warn"
rc_mutex = "warn"
create_dir = "warn"
filetype_is_file = "warn"
# Shorter forms: `bool::then`, `?` instead of a trailing `and_then` or
# `Err(e)?`, `format!`/`push_str` instead of `+`, `fs::read`.
if_then_some_else_none = "warn"
return_and_then = "warn"
try_err = "warn"
string_add = "warn"
verbose_file_reads = "warn"

# Identifiers use Latin script only, which rules out homoglyphs.
disallowed_script_idents = "warn"

# Unsafe code. These fire only in a crate that allows unsafe code.
undocumented_unsafe_blocks = "warn"
multiple_unsafe_ops_per_block = "warn"
unnecessary_safety_comment = "warn"
unnecessary_safety_doc = "warn"

[workspace.lints.rustdoc]
# An unpaired backtick breaks the rendering of the rest of the paragraph.
unescaped_backticks = "warn"

[workspace.lints.cargo]
# A dependency that no target uses only slows the build. Cargo checks
# `[dependencies]` and `[build-dependencies]`; cargo-machete in CI also
# covers `[dev-dependencies]`.
unused_dependencies = "deny"

[profile.release]
# Integer overflow behaves the same in debug and release builds.
overflow-checks = true
FILE_1_END

cat > clippy.toml <<'FILE_2_END'
# Copy to the workspace root. Clippy reads the nearest clippy.toml and does
# not merge it with files in parent directories: a crate with its own file
# repeats these settings (see core-clippy.toml).
#
# The default cognitive-complexity-threshold is intentional. Clippy itself
# warns that the lint does not measure how hard a function is to read and
# points to function length and nesting instead, set below.
#
# Size limits, measured 2026-11-26 on a 30-module service: 50 lines and 4
# arguments flagged its functions that had grown by one more step or one
# more positional setting per feature (8 and 10 functions); the reference
# workspace stays clean. Nesting 3 flagged 39 ordinary `if` inside `for`
# inside a method (an `impl` block counts as a level), so it stays at 4.
# Without an explicit value `excessive_nesting` is off.
too-many-lines-threshold = 50
too-many-arguments-threshold = 4
excessive-nesting-threshold = 4
# A type above 125 points (10 per named type, tuple or array times its
# depth, 50 per fn pointer or trait object times its depth) is usually an
# unnamed tuple in a signature; the default of 250 lets them through.
type-complexity-threshold = 125
# At most three one-letter bindings in a scope.
single-char-binding-names-threshold = 3

# `arbitrary_source_item_ordering` checks only the order of items in a
# module (see cargo-workspace.toml); the other kinds would sort fields,
# variants and methods alphabetically.
source-item-ordering = ["module"]

# Applications do not publish an API, so lints that would change a public
# signature apply to public items too.
avoid-breaking-exported-api = false

# Logs go through `tracing`. The paths of a crate that is not a direct
# dependency are ignored, so `log` pulled in by another crate costs nothing.
disallowed-macros = [
    { path = "log::error", reason = "log with tracing::error, with structured fields" },
    { path = "log::warn", reason = "log with tracing::warn, with structured fields" },
    { path = "log::info", reason = "log with tracing::info, with structured fields" },
    { path = "log::debug", reason = "log with tracing::debug, with structured fields" },
    { path = "log::trace", reason = "log with tracing::trace, with structured fields" },
]

# Tests may fail fast, but they stay silent: `cargo test` shows output only
# for a failing test, and assertions carry the result, so print and dbg!
# stay forbidden in tests as well. These keys cover `#[test]` functions and
# `#[cfg(test)]` modules only. Helper functions in integration tests under
# `tests/` are ordinary code for clippy, so such a file starts with
# `#![allow(clippy::unwrap_used, clippy::expect_used, reason = "...")]`.
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
allow-dbg-in-tests = false
allow-print-in-tests = false
allow-indexing-slicing-in-tests = true

# Roles, modes and states are enums, not bool flags. A boundary DTO with
# independent flags, such as CLI arguments, states the exception with
# `#[expect(clippy::struct_excessive_bools, reason = "...")]`.
max-fn-params-bools = 0
max-struct-bools = 1

# Queues are bounded. Paths of crates that are not dependencies are ignored,
# so the list covers the usual channel crates. A queue whose growth is bounded
# by another proven condition states it with
# `#[expect(clippy::disallowed_methods, reason = "...")]`.
disallowed-methods = [
    { path = "std::sync::mpsc::channel", reason = "unbounded queue: use std::sync::mpsc::sync_channel with a capacity" },
    { path = "tokio::sync::mpsc::unbounded_channel", reason = "unbounded queue: use tokio::sync::mpsc::channel with a capacity" },
    { path = "crossbeam_channel::unbounded", reason = "unbounded queue: use crossbeam_channel::bounded" },
    { path = "crossbeam::channel::unbounded", reason = "unbounded queue: use crossbeam::channel::bounded" },
    { path = "futures::channel::mpsc::unbounded", reason = "unbounded queue: use futures::channel::mpsc::channel" },
    { path = "flume::unbounded", reason = "unbounded queue: use flume::bounded" },
    { path = "async_channel::unbounded", reason = "unbounded queue: use async_channel::bounded" },
    # The working directory belongs to the whole process, and under
    # `cargo test` the tests of one binary run as threads of one process.
    # A program that changes it on purpose states it with
    # `#[expect(clippy::disallowed_methods, reason = "...")]`.
    { path = "std::env::set_current_dir", reason = "changes the working directory of the whole process: pass paths explicitly, or use std::process::Command::current_dir for a child process" },
]

# A span guard held across `.await` attaches events of other tasks to the
# span.
await-holding-invalid-types = [
    { path = "tracing::span::Entered", reason = "instrument the future with tracing::Instrument::instrument instead of holding span.enter() across .await" },
    { path = "tracing::span::EnteredSpan", reason = "instrument the future with tracing::Instrument::instrument instead of holding span.entered() across .await" },
]
FILE_2_END

cat > deny.toml <<'FILE_3_END'
# Copy to the workspace root. CI runs `cargo deny --locked check`.
# Install: cargo install --locked cargo-deny

[graph]
all-features = true

[advisories]
# Vulnerabilities from the RustSec database always fail the check. Unmaintained
# and unsound crates are reported anywhere in the graph; yanked versions fail.
unmaintained = "all"
unsound = "all"
yanked = "deny"
ignore = []

[licenses]
allow = [
    "0BSD",
    "Apache-2.0",
    "Apache-2.0 WITH LLVM-exception",
    "BSD-2-Clause",
    "BSD-3-Clause",
    "BSL-1.0",
    "CC0-1.0",
    "CDLA-Permissive-2.0",
    "ISC",
    "MIT",
    "MIT-0",
    "Unicode-3.0",
    "Zlib",
]
confidence-threshold = 0.8
# The lists cover many projects; an entry unused in this one is not an error.
unused-allowed-license = "allow"
unused-license-exception = "allow"
# Other licenses are allowed only for a known crate, so a new dependency under
# MPL, OpenSSL or NCSA stops CI until it is reviewed.
exceptions = [
    # Cryptography provider of rustls.
    { allow = ["OpenSSL"], crate = "aws-lc-sys" },
    # Dependency of `dirs`.
    { allow = ["MPL-2.0"], crate = "option-ext" },
    # Fuzzing harness.
    { allow = ["NCSA"], crate = "libfuzzer-sys" },
]

[licenses.private]
# Workspace crates have `publish = false` and no license field.
ignore = true

[bans]
multiple-versions = "warn"
wildcards = "deny"
# Path dependencies between private workspace crates have no version.
allow-wildcard-paths = true
deny = [
    { crate = "openssl-sys", reason = "TLS goes through rustls; lift this ban only in a project that needs OpenSSL" },
    { crate = "native-tls", reason = "TLS goes through rustls; lift this ban only in a project that needs OpenSSL" },
]

[sources]
unknown-registry = "deny"
unknown-git = "deny"
allow-registry = ["https://github.com/rust-lang/crates.io-index"]
FILE_3_END

cat > rust-toolchain.toml <<'FILE_4_END'
# Copy to the workspace root. The project builds with the current stable
# release: `rustup update` brings a new compiler, and the warnings it brings
# are fixed in a separate change.
[toolchain]
channel = "stable"
components = ["rust-analyzer", "rustfmt", "clippy"]
FILE_4_END

cat > rustfmt.toml <<'FILE_5_END'
hard_tabs = false
max_width = 80
reorder_imports = true
reorder_modules = true
fn_call_width = 80
FILE_5_END

mkdir -p ci

cat > ci/check.sh <<'FILE_6_END'
#!/usr/bin/env sh
set -eu

# Needs cargo-deny and cargo-machete:
#     cargo install --locked cargo-deny cargo-machete
cargo fmt --all --check
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --locked
# Broken intra-doc links and other rustdoc lints fire only when the docs are
# built; private items are included because applications document them too.
RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --document-private-items --locked
cargo deny --locked check
cargo machete
# Copy templates/ci/file-size.sh and item-order.sh to ci/. file-size.sh: no
# source file over 250 code lines or with more than 5 items visible outside
# it, tests and comments not counted. item-order.sh: a type or helper is
# declared above its first use, an impl follows its type. The plugin hook
# runs both without arguments, so a project changes a limit in the default
# at the top of the script.
bash ci/file-size.sh
bash ci/item-order.sh

# A workspace with a functional core crate checks its dependency graph too
# (templates/core-deny.toml):
#     cargo deny --locked --manifest-path domain/Cargo.toml \
#         --config domain/deny.toml check bans

# A crate that allows unsafe code also runs its tests under Miri:
#     cargo +nightly miri test --package <crate>

# A crate that exports a C ABI checks that its committed header matches the
# Rust sources (templates/cbindgen.toml). Not `--verify`: on a mismatch it
# rewrites the header, and the next run passes. Pin the cbindgen version, its
# output format changes between versions:
#     cargo install --locked cbindgen@<version>
#     header=$(mktemp)
#     cbindgen --config crates/<crate>/cbindgen.toml --crate <package> \
#         --output "$header"
#     diff -u crates/<crate>/include/<name>.h "$header"
FILE_6_END

mkdir -p ci

cat > ci/file-size.sh <<'FILE_7_END'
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
FILE_7_END

mkdir -p ci

cat > ci/item-order.sh <<'FILE_8_END'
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
FILE_8_END

mkdir -p domain

cat > domain/Cargo.toml <<'FILE_9_END'
[package]
name = "library-domain"
version = "0.1.0"
edition = "2024"
publish.workspace = true

[lints]
workspace = true

[dependencies]
chrono.workspace = true
thiserror.workspace = true

[dev-dependencies]
assert2.workspace = true
FILE_9_END

mkdir -p domain

cat > domain/clippy.toml <<'FILE_10_END'
# Copy to the directory of the functional core crate (next to its
# Cargo.toml). Clippy does not merge this file with the root clippy.toml, so
# it repeats every root setting and adds the effects that core must not
# perform: core receives time, environment, randomness and I/O results as
# arguments from the imperative shell.
#
# The default cognitive-complexity-threshold is intentional. Clippy itself
# warns that the lint does not measure how hard a function is to read and
# points to function length and nesting instead, set below.
#
# Size limits, measured 2026-11-26 on a 30-module service: 50 lines and 4
# arguments flagged its functions that had grown by one more step or one
# more positional setting per feature (8 and 10 functions); the reference
# workspace stays clean. Nesting 3 flagged 39 ordinary `if` inside `for`
# inside a method (an `impl` block counts as a level), so it stays at 4.
# Without an explicit value `excessive_nesting` is off.
too-many-lines-threshold = 50
too-many-arguments-threshold = 4
excessive-nesting-threshold = 4
# A type above 125 points (10 per named type, tuple or array times its
# depth, 50 per fn pointer or trait object times its depth) is usually an
# unnamed tuple in a signature; the default of 250 lets them through.
type-complexity-threshold = 125
# At most three one-letter bindings in a scope.
single-char-binding-names-threshold = 3

# `arbitrary_source_item_ordering` checks only the order of items in a
# module (see cargo-workspace.toml); the other kinds would sort fields,
# variants and methods alphabetically.
source-item-ordering = ["module"]

# Applications do not publish an API, so lints that would change a public
# signature apply to public items too.
avoid-breaking-exported-api = false

# Logs go through `tracing`. The paths of a crate that is not a direct
# dependency are ignored, so `log` pulled in by another crate costs nothing.
disallowed-macros = [
    { path = "log::error", reason = "log with tracing::error, with structured fields" },
    { path = "log::warn", reason = "log with tracing::warn, with structured fields" },
    { path = "log::info", reason = "log with tracing::info, with structured fields" },
    { path = "log::debug", reason = "log with tracing::debug, with structured fields" },
    { path = "log::trace", reason = "log with tracing::trace, with structured fields" },
]

# Root settings, kept identical to templates/clippy.toml.
allow-unwrap-in-tests = true
allow-expect-in-tests = true
allow-panic-in-tests = true
allow-dbg-in-tests = false
allow-print-in-tests = false
allow-indexing-slicing-in-tests = true

max-fn-params-bools = 0
max-struct-bools = 1

await-holding-invalid-types = [
    { path = "tracing::span::Entered", reason = "instrument the future with tracing::Instrument::instrument instead of holding span.enter() across .await" },
    { path = "tracing::span::EnteredSpan", reason = "instrument the future with tracing::Instrument::instrument instead of holding span.entered() across .await" },
]

disallowed-methods = [
    # Root settings: queues are bounded.
    { path = "std::sync::mpsc::channel", reason = "unbounded queue: use std::sync::mpsc::sync_channel with a capacity" },
    { path = "tokio::sync::mpsc::unbounded_channel", reason = "unbounded queue: use tokio::sync::mpsc::channel with a capacity" },
    { path = "crossbeam_channel::unbounded", reason = "unbounded queue: use crossbeam_channel::bounded" },
    { path = "crossbeam::channel::unbounded", reason = "unbounded queue: use crossbeam::channel::bounded" },
    { path = "futures::channel::mpsc::unbounded", reason = "unbounded queue: use futures::channel::mpsc::channel" },
    { path = "flume::unbounded", reason = "unbounded queue: use flume::bounded" },
    { path = "async_channel::unbounded", reason = "unbounded queue: use async_channel::bounded" },
    # Root settings: the working directory belongs to the whole process.
    { path = "std::env::set_current_dir", reason = "changes the working directory of the whole process: pass paths explicitly, or use std::process::Command::current_dir for a child process" },
    # Core: time comes from the shell.
    { path = "std::time::SystemTime::now", reason = "core is pure: read the clock in the shell and pass the time as an argument" },
    { path = "std::time::Instant::now", reason = "core is pure: read the clock in the shell and pass the instant as an argument" },
    { path = "tokio::time::Instant::now", reason = "core is pure: read the clock in the shell and pass the instant as an argument" },
    { path = "chrono::Utc::now", reason = "core is pure: read the clock in the shell and pass the time as an argument" },
    { path = "chrono::Local::now", reason = "core is pure: read the clock in the shell and pass the time as an argument" },
    { path = "time::OffsetDateTime::now_utc", reason = "core is pure: read the clock in the shell and pass the time as an argument" },
    { path = "time::OffsetDateTime::now_local", reason = "core is pure: read the clock in the shell and pass the time as an argument" },
    # Core: environment, arguments and working directory come from the shell.
    { path = "std::env::var", reason = "core is pure: read configuration in the shell and pass a typed value" },
    { path = "std::env::var_os", reason = "core is pure: read configuration in the shell and pass a typed value" },
    { path = "std::env::vars", reason = "core is pure: read configuration in the shell and pass a typed value" },
    { path = "std::env::vars_os", reason = "core is pure: read configuration in the shell and pass a typed value" },
    { path = "std::env::args", reason = "core is pure: parse arguments in the shell and pass a typed value" },
    { path = "std::env::args_os", reason = "core is pure: parse arguments in the shell and pass a typed value" },
    { path = "std::env::current_dir", reason = "core is pure: resolve paths in the shell and pass them as arguments" },
    # Core: randomness and generated identifiers come from the shell.
    { path = "rand::random", reason = "core is pure: generate randomness in the shell and pass the value" },
    { path = "rand::rng", reason = "core is pure: generate randomness in the shell and pass the value" },
    { path = "rand::thread_rng", reason = "core is pure: generate randomness in the shell and pass the value" },
    { path = "uuid::Uuid::new_v4", reason = "core is pure: generate identifiers in the shell and pass them" },
    { path = "uuid::Uuid::now_v7", reason = "core is pure: generate identifiers in the shell and pass them" },
    # Core: threads and tasks belong to the shell.
    { path = "std::thread::spawn", reason = "core is pure: spawning belongs to the shell" },
    { path = "tokio::spawn", reason = "core is pure: spawning belongs to the shell" },
    { path = "tokio::task::spawn", reason = "core is pure: spawning belongs to the shell" },
    { path = "tokio::task::spawn_blocking", reason = "core is pure: spawning belongs to the shell" },
    # Core: standard streams and the file system belong to the shell.
    { path = "std::io::stdin", reason = "core is pure: read input in the shell and pass the data" },
    { path = "std::io::stdout", reason = "core is pure: write output in the shell" },
    { path = "std::io::stderr", reason = "core is pure: write output in the shell" },
    { path = "std::fs::read", reason = "core is pure: read files in the shell and pass the data" },
    { path = "std::fs::read_to_string", reason = "core is pure: read files in the shell and pass the data" },
    { path = "std::fs::read_dir", reason = "core is pure: read directories in the shell and pass the data" },
    { path = "std::fs::metadata", reason = "core is pure: query the file system in the shell" },
    { path = "std::fs::write", reason = "core is pure: return the data and write it in the shell" },
    { path = "std::fs::copy", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::rename", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::create_dir", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::create_dir_all", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::remove_file", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::remove_dir", reason = "core is pure: change the file system in the shell" },
    { path = "std::fs::remove_dir_all", reason = "core is pure: change the file system in the shell" },
]

# Core: files, sockets and processes belong to the shell.
disallowed-types = [
    { path = "std::fs::File", reason = "core is pure: open files in the shell and pass the data" },
    { path = "std::fs::OpenOptions", reason = "core is pure: open files in the shell and pass the data" },
    { path = "std::net::TcpStream", reason = "core is pure: network I/O belongs to the shell" },
    { path = "std::net::TcpListener", reason = "core is pure: network I/O belongs to the shell" },
    { path = "std::net::UdpSocket", reason = "core is pure: network I/O belongs to the shell" },
    { path = "std::process::Command", reason = "core is pure: run processes in the shell" },
    { path = "std::process::Child", reason = "core is pure: run processes in the shell" },
    { path = "tokio::fs::File", reason = "core is pure: open files in the shell and pass the data" },
    { path = "tokio::net::TcpStream", reason = "core is pure: network I/O belongs to the shell" },
    { path = "tokio::net::TcpListener", reason = "core is pure: network I/O belongs to the shell" },
    { path = "tokio::net::UdpSocket", reason = "core is pure: network I/O belongs to the shell" },
    { path = "tokio::process::Command", reason = "core is pure: run processes in the shell" },
]
FILE_10_END

mkdir -p domain

cat > domain/deny.toml <<'FILE_11_END'
# Copy to the directory of the functional core crate (next to its
# Cargo.toml). CI checks the dependency graph rooted at core only:
#
#     cargo deny --locked --manifest-path domain/Cargo.toml \
#         --config domain/deny.toml check bans
#
# Transitive dependencies count; dev-dependencies do not, so tests of core
# may still use a runtime.

[graph]
exclude-dev = true

[bans]
deny = [
    # Network.
    { crate = "reqwest", reason = "core performs no network I/O; the shell does" },
    { crate = "hyper", reason = "core performs no network I/O; the shell does" },
    { crate = "axum", reason = "core performs no network I/O; the shell does" },
    { crate = "tonic", reason = "core performs no network I/O; the shell does" },
    { crate = "ureq", reason = "core performs no network I/O; the shell does" },
    # Async runtimes.
    { crate = "tokio", reason = "core is synchronous and pure; the runtime belongs to the shell" },
    { crate = "async-std", reason = "core is synchronous and pure; the runtime belongs to the shell" },
    { crate = "smol", reason = "core is synchronous and pure; the runtime belongs to the shell" },
    # Databases.
    { crate = "sqlx", reason = "core does not talk to a database; the shell does" },
    { crate = "diesel", reason = "core does not talk to a database; the shell does" },
    { crate = "rusqlite", reason = "core does not talk to a database; the shell does" },
    { crate = "sea-orm", reason = "core does not talk to a database; the shell does" },
    { crate = "redis", reason = "core does not talk to a database; the shell does" },
    # Processes and remote shells.
    { crate = "openssh", reason = "core runs no processes or remote sessions; the shell does" },
]
FILE_11_END

mkdir -p domain/src

cat > domain/src/calendar.rs <<'FILE_12_END'
use chrono::{Days, NaiveDate};

/// Adds days to a date. The calendar ends in the year 262142: saturating
/// there keeps every operation total, and a library that lends that far
/// ahead does not exist.
pub(crate) fn add_days(date: NaiveDate, days: Days) -> NaiveDate {
    date.checked_add_days(days).unwrap_or(NaiveDate::MAX)
}
FILE_12_END

mkdir -p domain/src

cat > domain/src/event.rs <<'FILE_13_END'
use chrono::NaiveDate;

use crate::{isbn::Isbn, member::MemberId, money::Cents};

/// A fact the shell turns into notifications, logs or stored history.
#[derive(Debug, Clone, PartialEq, Eq)]
pub enum Event {
    /// A copy came back. `fine` is zero for a copy returned on time.
    Returned {
        member: MemberId,
        isbn: Isbn,
        fine: Cents,
    },
    /// A copy is held for the member until `lapses_on`: from that day the
    /// hold is over if the member has not borrowed the copy.
    CopyHeld {
        member: MemberId,
        isbn: Isbn,
        lapses_on: NaiveDate,
    },
    /// The member did not borrow the held copy in time.
    HoldLapsed { member: MemberId, isbn: Isbn },
}
FILE_13_END

mkdir -p domain/src

cat > domain/src/isbn.rs <<'FILE_14_END'
use std::{fmt, str::FromStr};

use thiserror::Error;

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum IsbnError {
    #[error("an ISBN-13 has 13 digits, found {found}")]
    Length { found: usize },
    #[error("{0:?} is not a digit")]
    NotADigit(char),
    #[error("an ISBN-13 starts with 978 or 979")]
    Prefix,
    #[error("the check digit does not match the other digits")]
    Checksum,
}

/// An ISBN-13, kept as its 13 digits. Hyphens and spaces are accepted on
/// input and dropped, so two spellings of one number are equal. ISBN-10 is
/// not accepted: convert it to ISBN-13 at the boundary.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Isbn(u64);

impl Isbn {
    const LENGTH: usize = 13;
    const RADIX: u32 = 10;
    const SEPARATORS: [char; 2] = ['-', ' '];
    const PREFIXES: [[u32; 3]; 2] = [[9, 7, 8], [9, 7, 9]];
    /// Digits are weighted 1, 3, 1, 3, ... and the sum must divide by 10.
    const WEIGHTS: [u32; 2] = [1, 3];
    const CHECK_MODULUS: u32 = 10;
}

impl FromStr for Isbn {
    type Err = IsbnError;

    fn from_str(raw: &str) -> Result<Self, Self::Err> {
        let digits = raw
            .chars()
            .filter(|c| !Self::SEPARATORS.contains(c))
            .map(|c| c.to_digit(Self::RADIX).ok_or(IsbnError::NotADigit(c)))
            .collect::<Result<Vec<u32>, _>>()?;
        if digits.len() != Self::LENGTH {
            let found = digits.len();
            return Err(IsbnError::Length { found });
        }
        if !Self::PREFIXES
            .iter()
            .any(|prefix| digits.starts_with(prefix))
        {
            return Err(IsbnError::Prefix);
        }
        let weighted: u32 = digits
            .iter()
            .zip(Self::WEIGHTS.iter().cycle())
            .map(|(digit, weight)| digit * weight)
            .sum();
        if !weighted.is_multiple_of(Self::CHECK_MODULUS) {
            return Err(IsbnError::Checksum);
        }
        let number = digits.iter().fold(0_u64, |acc, digit| {
            acc * u64::from(Self::RADIX) + u64::from(*digit)
        });
        Ok(Self(number))
    }
}

impl fmt::Display for Isbn {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "{:0width$}", self.0, width = Self::LENGTH)
    }
}
FILE_14_END

mkdir -p domain/src

cat > domain/src/lib.rs <<'FILE_15_END'
//! Domain model of the library lending service.
//!
//! The crate is the functional core: it does no I/O and never reads the
//! clock. The shell tells [`Library`] what day it is with
//! [`Library::advance_to`], applies the [`Event`]s that operations return,
//! and stores the state however it likes.
//!
//! Rules the model keeps:
//!
//! - a copy is lent for 21 days; each day it comes back after the due date
//!   costs the member 10 cents;
//! - a member whose unpaid fines are over $5.00 cannot borrow;
//! - every book has a queue of reservations. A returned copy is held for the
//!   first member in the queue for 3 days, then it goes to the next one, and
//!   to the shelf when nobody is waiting;
//! - a member has at most one copy of a title: borrowed, held or queued.

mod book;
mod calendar;
mod event;
mod isbn;
mod library;
mod loan;
mod member;
mod money;

pub use book::{
    BlankTitle, Book, Hold, LendRefusal, NotBorrowed, ReserveRefusal, Title,
};
pub use event::Event;
pub use isbn::{Isbn, IsbnError};
pub use library::{
    AlreadyInCatalog, AlreadyRegistered, BorrowError, ClockWentBack, Library,
    PayFineError, ReserveError, ReturnError,
};
pub use loan::Loan;
pub use member::{
    BlankName, FinesOverLimit, Member, MemberId, MemberName, Overpayment,
};
pub use money::Cents;
FILE_15_END

mkdir -p domain/src

cat > domain/src/loan.rs <<'FILE_16_END'
use chrono::{Days, NaiveDate};

use crate::{calendar, isbn::Isbn, member::MemberId, money::Cents};

/// A copy lent to a member, as handed back to the shell.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Loan {
    member: MemberId,
    isbn: Isbn,
    due_on: NaiveDate,
}

impl Loan {
    /// A copy is lent for this long.
    pub const PERIOD: Days = Days::new(21);
    /// Charged for every day a copy comes back after its due date.
    pub const LATE_FEE_PER_DAY: Cents = Cents::from_cents(10);

    pub(crate) const fn new(
        member: MemberId,
        isbn: Isbn,
        due_on: NaiveDate,
    ) -> Self {
        Self {
            member,
            isbn,
            due_on,
        }
    }

    pub const fn member(&self) -> MemberId {
        self.member
    }

    pub const fn isbn(&self) -> Isbn {
        self.isbn
    }

    /// The last day the copy can come back without a fine.
    pub const fn due_on(&self) -> NaiveDate {
        self.due_on
    }

    pub(crate) fn due_date(borrowed_on: NaiveDate) -> NaiveDate {
        calendar::add_days(borrowed_on, Self::PERIOD)
    }

    /// A copy returned on the due date or earlier costs nothing.
    pub(crate) fn late_fee(due_on: NaiveDate, returned_on: NaiveDate) -> Cents {
        let late_days = returned_on
            .signed_duration_since(due_on)
            .num_days()
            .max(0)
            .unsigned_abs();
        Self::LATE_FEE_PER_DAY.saturating_mul(late_days)
    }
}
FILE_16_END

mkdir -p domain/src

cat > domain/src/money.rs <<'FILE_17_END'
use std::fmt;

/// An amount of money in whole cents. Fines never go below zero, so the
/// amount is unsigned.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct Cents(u64);

impl Cents {
    pub const ZERO: Self = Self(0);

    pub const fn from_cents(cents: u64) -> Self {
        Self(cents)
    }

    pub const fn get(self) -> u64 {
        self.0
    }

    pub(crate) const fn saturating_add(self, other: Self) -> Self {
        Self(self.0.saturating_add(other.0))
    }

    pub(crate) const fn saturating_mul(self, times: u64) -> Self {
        Self(self.0.saturating_mul(times))
    }

    pub(crate) fn checked_sub(self, other: Self) -> Option<Self> {
        self.0.checked_sub(other.0).map(Self)
    }
}

impl fmt::Display for Cents {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        const CENTS_PER_DOLLAR: u64 = 100;
        let dollars = self.0 / CENTS_PER_DOLLAR;
        let cents = self.0 % CENTS_PER_DOLLAR;
        write!(f, "${dollars}.{cents:02}")
    }
}
FILE_17_END

mkdir -p domain/src/book

cat > domain/src/book/hold.rs <<'FILE_18_END'
use chrono::{Days, NaiveDate};

use crate::{calendar, member::MemberId};

/// A returned copy kept aside for the member at the front of the queue.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub struct Hold {
    member: MemberId,
    lapses_on: NaiveDate,
}

impl Hold {
    /// A copy is held for this many days, starting on the day it is freed.
    pub const PERIOD: Days = Days::new(3);

    pub(crate) fn start(member: MemberId, freed_on: NaiveDate) -> Self {
        let lapses_on = calendar::add_days(freed_on, Self::PERIOD);
        Self { member, lapses_on }
    }

    pub const fn member(&self) -> MemberId {
        self.member
    }

    /// The first day the member can no longer claim the copy: a copy freed
    /// on day 0 can be borrowed on days 0, 1 and 2.
    pub const fn lapses_on(&self) -> NaiveDate {
        self.lapses_on
    }

    pub(crate) fn has_lapsed_by(&self, today: NaiveDate) -> bool {
        self.lapses_on <= today
    }
}
FILE_18_END

mkdir -p domain/src/book

cat > domain/src/book/mod.rs <<'FILE_19_END'
mod hold;
mod title;

pub use hold::Hold;
pub use title::{BlankTitle, Title};

use std::{
    collections::{BTreeMap, VecDeque},
    iter,
    num::NonZeroUsize,
};

use chrono::NaiveDate;
use thiserror::Error;

use crate::{
    event::Event, isbn::Isbn, loan::Loan, member::MemberId, money::Cents,
};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
pub enum LendRefusal {
    #[error("the member already has a copy of this book")]
    AlreadyBorrowed,
    #[error("no copy is free for this member")]
    NoCopyAvailable,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
pub enum ReserveRefusal {
    #[error("the member already has a copy of this book")]
    AlreadyBorrowed,
    #[error("a copy is already held for the member")]
    AlreadyHolding,
    #[error("the member is already in the queue")]
    AlreadyQueued,
    #[error("a copy is on the shelf: borrow it instead of reserving")]
    CopyOnShelf,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("member {member} has no copy of book {isbn} to return")]
pub struct NotBorrowed {
    pub member: MemberId,
    pub isbn: Isbn,
}

/// What a returned copy led to: the fine to charge and the events to publish.
pub(crate) struct TakenBack {
    pub(crate) fine: Cents,
    pub(crate) events: Vec<Event>,
}

/// How a member stands to a book. A member is in at most one of these at a
/// time, which is what lets a return find its loan by member alone.
enum Involvement {
    Borrowing,
    Holding { index: usize },
    Queued,
    Uninvolved,
}

/// A catalog entry with its copies, loans, holds and reservation queue.
///
/// Every copy is in exactly one place: lent, held for a member, or free on
/// the shelf. A free copy never sits on the shelf while somebody is queued:
/// it is held for the queue's first member the moment it is freed.
#[derive(Debug, Clone)]
pub struct Book {
    isbn: Isbn,
    title: Title,
    copies: NonZeroUsize,
    loans: BTreeMap<MemberId, NaiveDate>,
    holds: Vec<Hold>,
    queue: VecDeque<MemberId>,
}

impl Book {
    pub(crate) const fn new(
        isbn: Isbn,
        title: Title,
        copies: NonZeroUsize,
    ) -> Self {
        Self {
            isbn,
            title,
            copies,
            loans: BTreeMap::new(),
            holds: Vec::new(),
            queue: VecDeque::new(),
        }
    }

    pub const fn isbn(&self) -> Isbn {
        self.isbn
    }

    pub const fn title(&self) -> &Title {
        &self.title
    }

    pub const fn copies(&self) -> NonZeroUsize {
        self.copies
    }

    /// Copies that are neither lent nor held. Saturating never triggers: a
    /// copy leaves the shelf only in `lend` and `pass_on`, after checking.
    pub fn copies_on_shelf(&self) -> usize {
        let away = self.loans.len() + self.holds.len();
        self.copies.get().saturating_sub(away)
    }

    pub const fn holds(&self) -> &[Hold] {
        self.holds.as_slice()
    }

    /// Members waiting for a copy, first in line first.
    pub fn queue(&self) -> impl Iterator<Item = MemberId> {
        self.queue.iter().copied()
    }

    /// Lends a copy: the member's held copy, or one from the shelf. Returns
    /// the due date.
    pub(crate) fn lend(
        &mut self,
        member: MemberId,
        today: NaiveDate,
    ) -> Result<NaiveDate, LendRefusal> {
        let claimed = match self.involvement(member) {
            Involvement::Borrowing => Err(LendRefusal::AlreadyBorrowed),
            Involvement::Holding { index } => {
                self.holds.remove(index);
                Ok(())
            }
            Involvement::Queued => Err(LendRefusal::NoCopyAvailable),
            Involvement::Uninvolved if self.copies_on_shelf() == 0 => {
                Err(LendRefusal::NoCopyAvailable)
            }
            Involvement::Uninvolved => Ok(()),
        };
        claimed?;
        let due_on = Loan::due_date(today);
        self.loans.insert(member, due_on);
        Ok(due_on)
    }

    /// Puts the member at the end of the queue and returns the 1-based
    /// position.
    pub(crate) fn reserve(
        &mut self,
        member: MemberId,
    ) -> Result<NonZeroUsize, ReserveRefusal> {
        match self.involvement(member) {
            Involvement::Borrowing => Err(ReserveRefusal::AlreadyBorrowed),
            Involvement::Holding { .. } => Err(ReserveRefusal::AlreadyHolding),
            Involvement::Queued => Err(ReserveRefusal::AlreadyQueued),
            Involvement::Uninvolved if self.copies_on_shelf() > 0 => {
                Err(ReserveRefusal::CopyOnShelf)
            }
            Involvement::Uninvolved => {
                let position =
                    NonZeroUsize::MIN.saturating_add(self.queue.len());
                self.queue.push_back(member);
                Ok(position)
            }
        }
    }

    /// Takes the member's copy back and passes it to the queue if anybody
    /// is waiting.
    pub(crate) fn take_back(
        &mut self,
        member: MemberId,
        today: NaiveDate,
    ) -> Result<TakenBack, NotBorrowed> {
        let isbn = self.isbn;
        let due_on = self
            .loans
            .remove(&member)
            .ok_or(NotBorrowed { member, isbn })?;
        let fine = Loan::late_fee(due_on, today);
        let returned = Event::Returned { member, isbn, fine };
        let held = self.pass_on(today);
        let events = iter::once(returned).chain(held).collect();
        Ok(TakenBack { fine, events })
    }

    /// Ends every hold that has lapsed by `today`, oldest first, passing each
    /// copy to the next member in the queue. A copy passed on starts its hold
    /// on the day the previous one lapsed, not on `today`, so a long gap
    /// between calls does not give anybody extra days.
    pub(crate) fn settle(&mut self, today: NaiveDate) -> Vec<Event> {
        iter::from_fn(|| self.lapse_next(today)).flatten().collect()
    }

    fn lapse_next(&mut self, today: NaiveDate) -> Option<Vec<Event>> {
        let index = self.next_lapsed(today)?;
        let lapsed = self.holds.remove(index);
        let ended = Event::HoldLapsed {
            member: lapsed.member(),
            isbn: self.isbn,
        };
        let passed = self.pass_on(lapsed.lapses_on());
        Some(iter::once(ended).chain(passed).collect())
    }

    fn next_lapsed(&self, today: NaiveDate) -> Option<usize> {
        self.holds
            .iter()
            .enumerate()
            .filter(|(_, hold)| hold.has_lapsed_by(today))
            .min_by_key(|(_, hold)| hold.lapses_on())
            .map(|(index, _)| index)
    }

    /// A copy was freed on `freed_on`: hold it for the next member in the
    /// queue. With nobody waiting the copy is simply on the shelf.
    fn pass_on(&mut self, freed_on: NaiveDate) -> Option<Event> {
        let member = self.queue.pop_front()?;
        let hold = Hold::start(member, freed_on);
        self.holds.push(hold);
        Some(Event::CopyHeld {
            member,
            isbn: self.isbn,
            lapses_on: hold.lapses_on(),
        })
    }

    fn involvement(&self, member: MemberId) -> Involvement {
        if self.loans.contains_key(&member) {
            return Involvement::Borrowing;
        }
        let held = self.holds.iter().position(|h| h.member() == member);
        if let Some(index) = held {
            return Involvement::Holding { index };
        }
        if self.queue.contains(&member) {
            return Involvement::Queued;
        }
        Involvement::Uninvolved
    }
}
FILE_19_END

mkdir -p domain/src/book

cat > domain/src/book/title.rs <<'FILE_20_END'
use std::{fmt, str::FromStr};

use thiserror::Error;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("a title must not be blank")]
pub struct BlankTitle;

/// A book title without surrounding whitespace, never empty.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Title(String);

impl Title {
    pub const fn as_str(&self) -> &str {
        self.0.as_str()
    }
}

impl FromStr for Title {
    type Err = BlankTitle;

    fn from_str(raw: &str) -> Result<Self, Self::Err> {
        let trimmed = raw.trim();
        if trimmed.is_empty() {
            return Err(BlankTitle);
        }
        Ok(Self(trimmed.to_owned()))
    }
}

impl fmt::Display for Title {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}
FILE_20_END

mkdir -p domain/src/library

cat > domain/src/library/error.rs <<'FILE_21_END'
//! Why an operation of [`Library`](super::Library) was refused: one error
//! per operation.

use thiserror::Error;

use crate::{
    book::{LendRefusal, NotBorrowed, ReserveRefusal},
    isbn::Isbn,
    member::{FinesOverLimit, MemberId, Overpayment},
};

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum BorrowError {
    #[error("unknown member {0}")]
    UnknownMember(MemberId),
    #[error("unknown book {0}")]
    UnknownBook(Isbn),
    #[error(transparent)]
    FinesOverLimit(#[from] FinesOverLimit),
    #[error(transparent)]
    Refused(#[from] LendRefusal),
}

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum ReturnError {
    #[error("unknown member {0}")]
    UnknownMember(MemberId),
    #[error("unknown book {0}")]
    UnknownBook(Isbn),
    #[error(transparent)]
    NotBorrowed(#[from] NotBorrowed),
}

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum ReserveError {
    #[error("unknown member {0}")]
    UnknownMember(MemberId),
    #[error("unknown book {0}")]
    UnknownBook(Isbn),
    #[error(transparent)]
    Refused(#[from] ReserveRefusal),
}

#[derive(Debug, Clone, PartialEq, Eq, Error)]
pub enum PayFineError {
    #[error("unknown member {0}")]
    UnknownMember(MemberId),
    #[error(transparent)]
    Overpayment(#[from] Overpayment),
}
FILE_21_END

mkdir -p domain/src/library

cat > domain/src/library/mod.rs <<'FILE_22_END'
mod error;

use std::{
    collections::{BTreeMap, btree_map::Entry},
    num::NonZeroUsize,
};

use chrono::NaiveDate;
use thiserror::Error;

pub use self::error::{BorrowError, PayFineError, ReserveError, ReturnError};
use crate::{
    book::{Book, Title},
    event::Event,
    isbn::Isbn,
    loan::Loan,
    member::{Member, MemberId, MemberName},
    money::Cents,
};

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("book {0} is already in the catalog")]
pub struct AlreadyInCatalog(pub Isbn);

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("member {0} is already registered")]
pub struct AlreadyRegistered(pub MemberId);

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("the library is at {today}, it cannot go back to {requested}")]
pub struct ClockWentBack {
    pub today: NaiveDate,
    pub requested: NaiveDate,
}

/// The catalog, the members and the library's own calendar.
///
/// The library knows what day it is: the shell moves the day forward with
/// [`Library::advance_to`], and every other operation happens "today". All
/// holds that lapsed by today have been settled, so a held copy that is
/// offered is always still valid.
///
/// The shell should call `advance_to` with the real date before each
/// operation, and at least once a day so holds lapse on time and their
/// events are published.
#[derive(Debug, Clone)]
pub struct Library {
    today: NaiveDate,
    books: BTreeMap<Isbn, Book>,
    members: BTreeMap<MemberId, Member>,
}

impl Library {
    pub const fn new(today: NaiveDate) -> Self {
        Self {
            today,
            books: BTreeMap::new(),
            members: BTreeMap::new(),
        }
    }

    pub const fn today(&self) -> NaiveDate {
        self.today
    }

    pub fn book(&self, isbn: Isbn) -> Option<&Book> {
        self.books.get(&isbn)
    }

    pub fn member(&self, id: MemberId) -> Option<&Member> {
        self.members.get(&id)
    }

    pub fn add_book(
        &mut self,
        isbn: Isbn,
        title: Title,
        copies: NonZeroUsize,
    ) -> Result<(), AlreadyInCatalog> {
        match self.books.entry(isbn) {
            Entry::Occupied(_) => Err(AlreadyInCatalog(isbn)),
            Entry::Vacant(slot) => {
                slot.insert(Book::new(isbn, title, copies));
                Ok(())
            }
        }
    }

    pub fn register_member(
        &mut self,
        id: MemberId,
        name: MemberName,
    ) -> Result<(), AlreadyRegistered> {
        match self.members.entry(id) {
            Entry::Occupied(_) => Err(AlreadyRegistered(id)),
            Entry::Vacant(slot) => {
                slot.insert(Member::new(id, name));
                Ok(())
            }
        }
    }

    /// Moves the library's calendar to `date` and settles every hold that
    /// lapsed on the way. The same day again is allowed and changes nothing.
    pub fn advance_to(
        &mut self,
        date: NaiveDate,
    ) -> Result<Vec<Event>, ClockWentBack> {
        if date < self.today {
            let today = self.today;
            return Err(ClockWentBack {
                today,
                requested: date,
            });
        }
        self.today = date;
        let events = self
            .books
            .values_mut()
            .flat_map(|book| book.settle(date))
            .collect();
        Ok(events)
    }

    /// Lends a copy today. A member with a held copy takes the held one;
    /// otherwise a copy must be free on the shelf.
    pub fn borrow(
        &mut self,
        member: MemberId,
        isbn: Isbn,
    ) -> Result<Loan, BorrowError> {
        let borrower = self
            .members
            .get(&member)
            .ok_or(BorrowError::UnknownMember(member))?;
        borrower.can_borrow()?;
        let book = self
            .books
            .get_mut(&isbn)
            .ok_or(BorrowError::UnknownBook(isbn))?;
        let due_on = book.lend(member, self.today)?;
        Ok(Loan::new(member, isbn, due_on))
    }

    /// Takes a copy back today. A late copy costs the member a fine, and a
    /// copy that someone is waiting for is held for the first in the queue.
    pub fn return_copy(
        &mut self,
        member: MemberId,
        isbn: Isbn,
    ) -> Result<Vec<Event>, ReturnError> {
        let borrower = self
            .members
            .get_mut(&member)
            .ok_or(ReturnError::UnknownMember(member))?;
        let book = self
            .books
            .get_mut(&isbn)
            .ok_or(ReturnError::UnknownBook(isbn))?;
        let taken = book.take_back(member, self.today)?;
        borrower.charge(taken.fine);
        Ok(taken.events)
    }

    /// Queues the member for a book whose copies are all out. Returns the
    /// 1-based place in the queue.
    pub fn reserve(
        &mut self,
        member: MemberId,
        isbn: Isbn,
    ) -> Result<NonZeroUsize, ReserveError> {
        if !self.members.contains_key(&member) {
            return Err(ReserveError::UnknownMember(member));
        }
        let book = self
            .books
            .get_mut(&isbn)
            .ok_or(ReserveError::UnknownBook(isbn))?;
        let position = book.reserve(member)?;
        Ok(position)
    }

    pub fn pay_fine(
        &mut self,
        member: MemberId,
        amount: Cents,
    ) -> Result<(), PayFineError> {
        let payer = self
            .members
            .get_mut(&member)
            .ok_or(PayFineError::UnknownMember(member))?;
        payer.pay(amount)?;
        Ok(())
    }
}
FILE_22_END

mkdir -p domain/src/member

cat > domain/src/member/id.rs <<'FILE_23_END'
use std::fmt;

/// Identifies a member. The shell issues it; the core only compares it.
#[derive(Debug, Clone, Copy, PartialEq, Eq, PartialOrd, Ord, Hash)]
pub struct MemberId(u64);

impl From<u64> for MemberId {
    fn from(id: u64) -> Self {
        Self(id)
    }
}

impl fmt::Display for MemberId {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        write!(f, "#{}", self.0)
    }
}
FILE_23_END

mkdir -p domain/src/member

cat > domain/src/member/mod.rs <<'FILE_24_END'
mod id;
mod name;

pub use id::MemberId;
pub use name::{BlankName, MemberName};

use thiserror::Error;

use crate::money::Cents;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("unpaid fines of {due} are over the {limit} limit")]
pub struct FinesOverLimit {
    pub due: Cents,
    pub limit: Cents,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("{attempted} is more than the {due} that is owed")]
pub struct Overpayment {
    pub attempted: Cents,
    pub due: Cents,
}

#[derive(Debug, Clone, PartialEq, Eq)]
pub struct Member {
    id: MemberId,
    name: MemberName,
    fines_due: Cents,
}

impl Member {
    /// A member whose unpaid fines are over this amount cannot borrow.
    /// Exactly this amount is still fine.
    pub const FINE_LIMIT: Cents = Cents::from_cents(500);

    pub(crate) const fn new(id: MemberId, name: MemberName) -> Self {
        Self {
            id,
            name,
            fines_due: Cents::ZERO,
        }
    }

    pub const fn id(&self) -> MemberId {
        self.id
    }

    pub const fn name(&self) -> &MemberName {
        &self.name
    }

    pub const fn fines_due(&self) -> Cents {
        self.fines_due
    }

    pub fn can_borrow(&self) -> Result<(), FinesOverLimit> {
        if self.fines_due > Self::FINE_LIMIT {
            let due = self.fines_due;
            let limit = Self::FINE_LIMIT;
            return Err(FinesOverLimit { due, limit });
        }
        Ok(())
    }

    pub(crate) const fn charge(&mut self, fine: Cents) {
        self.fines_due = self.fines_due.saturating_add(fine);
    }

    /// Partial payments are fine; paying more than is owed is refused so a
    /// typo does not become a credit the model has no place for.
    pub(crate) fn pay(&mut self, amount: Cents) -> Result<(), Overpayment> {
        let due = self.fines_due;
        let left = due.checked_sub(amount).ok_or(Overpayment {
            attempted: amount,
            due,
        })?;
        self.fines_due = left;
        Ok(())
    }
}
FILE_24_END

mkdir -p domain/src/member

cat > domain/src/member/name.rs <<'FILE_25_END'
use std::{fmt, str::FromStr};

use thiserror::Error;

#[derive(Debug, Clone, Copy, PartialEq, Eq, Error)]
#[error("a member name must not be blank")]
pub struct BlankName;

/// A member name without surrounding whitespace, never empty.
#[derive(Debug, Clone, PartialEq, Eq)]
pub struct MemberName(String);

impl MemberName {
    pub const fn as_str(&self) -> &str {
        self.0.as_str()
    }
}

impl FromStr for MemberName {
    type Err = BlankName;

    fn from_str(raw: &str) -> Result<Self, Self::Err> {
        let trimmed = raw.trim();
        if trimmed.is_empty() {
            return Err(BlankName);
        }
        Ok(Self(trimmed.to_owned()))
    }
}

impl fmt::Display for MemberName {
    fn fmt(&self, f: &mut fmt::Formatter<'_>) -> fmt::Result {
        f.write_str(&self.0)
    }
}
FILE_25_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/catalog.rs <<'FILE_26_END'
use std::num::NonZeroUsize;

use assert2::{assert, check};
use library_domain::{
    AlreadyInCatalog, AlreadyRegistered, BlankName, BlankTitle, BorrowError,
    MemberName, Title,
};

use crate::support::{CLRS, EFFECTIVE_JAVA, isbn, library_with_copies, member};

#[test]
fn a_book_cannot_be_added_to_the_catalog_twice() {
    let mut sut = library_with_copies(1);
    let title = "Another edition".parse().unwrap();

    let result = sut.add_book(isbn(CLRS), title, NonZeroUsize::MIN);

    assert!(let Err(AlreadyInCatalog(duplicate)) = result);
    check!(duplicate == isbn(CLRS));
}

#[test]
fn a_member_cannot_be_registered_twice() {
    let mut sut = library_with_copies(1);
    let name = "Someone else".parse().unwrap();

    let result = sut.register_member(member(1), name);

    assert!(let Err(AlreadyRegistered(duplicate)) = result);
    check!(duplicate == member(1));
}

#[test]
fn a_blank_title_is_refused() {
    let result = "   ".parse::<Title>();

    assert!(let Err(BlankTitle) = result);
}

#[test]
fn a_blank_member_name_is_refused() {
    let result = "".parse::<MemberName>();

    assert!(let Err(BlankName) = result);
}

#[test]
fn a_new_book_has_all_its_copies_on_the_shelf() {
    let sut = library_with_copies(3);

    let found = sut.book(isbn(CLRS));

    assert!(let Some(book) = found);
    check!(book.copies_on_shelf() == 3);
    check!(book.holds().is_empty());
    check!(book.queue().next().is_none());
}

#[test]
fn borrowing_an_unknown_book_is_refused() {
    let mut sut = library_with_copies(1);

    let result = sut.borrow(member(1), isbn(EFFECTIVE_JAVA));

    assert!(let Err(BorrowError::UnknownBook(unknown)) = result);
    check!(unknown == isbn(EFFECTIVE_JAVA));
}

#[test]
fn borrowing_for_an_unknown_member_is_refused() {
    let mut sut = library_with_copies(1);

    let result = sut.borrow(member(99), isbn(CLRS));

    assert!(let Err(BorrowError::UnknownMember(unknown)) = result);
    check!(unknown == member(99));
}
FILE_26_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/fines.rs <<'FILE_27_END'
use assert2::{assert, check};
use library_domain::{BorrowError, Cents, Library, Overpayment, PayFineError};

use crate::support::{CLRS, day, isbn, library_with_copies, member};

/// Member 1 has returned a copy `late_days` days late: the fine is 10 cents
/// for each of them.
fn library_where_member_one_returned_late(late_days: u64) -> Library {
    let mut library = library_with_copies(1);
    library.borrow(member(1), isbn(CLRS)).unwrap();
    library.advance_to(day(21 + late_days)).unwrap();
    library.return_copy(member(1), isbn(CLRS)).unwrap();
    library
}

#[test]
fn a_member_who_owes_exactly_five_dollars_can_still_borrow() {
    let mut sut = library_where_member_one_returned_late(50);

    let result = sut.borrow(member(1), isbn(CLRS));

    assert!(let Ok(_) = result);
}

#[test]
fn a_member_who_owes_more_than_five_dollars_cannot_borrow() {
    let mut sut = library_where_member_one_returned_late(51);

    let result = sut.borrow(member(1), isbn(CLRS));

    assert!(let Err(BorrowError::FinesOverLimit(over)) = result);
    check!(over.due == Cents::from_cents(510));
    check!(over.limit == Cents::from_cents(500));
}

#[test]
fn paying_part_of_the_fine_lets_the_member_borrow_again() {
    let mut sut = library_where_member_one_returned_late(51);
    sut.pay_fine(member(1), Cents::from_cents(10)).unwrap();

    let result = sut.borrow(member(1), isbn(CLRS));

    assert!(let Ok(_) = result);
    let fines_due = sut.member(member(1)).unwrap().fines_due();
    check!(fines_due == Cents::from_cents(500));
}

#[test]
fn paying_more_than_is_owed_is_refused_and_changes_nothing() {
    let mut sut = library_where_member_one_returned_late(3);

    let result = sut.pay_fine(member(1), Cents::from_cents(40));

    let expected = Overpayment {
        attempted: Cents::from_cents(40),
        due: Cents::from_cents(30),
    };
    assert!(let Err(PayFineError::Overpayment(refusal)) = result);
    check!(refusal == expected);
    check!(sut.member(member(1)).unwrap().fines_due() == Cents::from_cents(30));
}

#[test]
fn paying_the_whole_fine_clears_it() {
    let mut sut = library_where_member_one_returned_late(3);

    let result = sut.pay_fine(member(1), Cents::from_cents(30));

    assert!(let Ok(()) = result);
    check!(sut.member(member(1)).unwrap().fines_due() == Cents::ZERO);
}

#[test]
fn fines_of_one_member_do_not_block_another() {
    let mut sut = library_where_member_one_returned_late(51);

    let result = sut.borrow(member(2), isbn(CLRS));

    assert!(let Ok(_) = result);
}

#[test]
fn paying_for_an_unknown_member_is_refused() {
    let mut sut = library_with_copies(1);

    let result = sut.pay_fine(member(99), Cents::from_cents(10));

    assert!(let Err(PayFineError::UnknownMember(unknown)) = result);
    check!(unknown == member(99));
}
FILE_27_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/isbn.rs <<'FILE_28_END'
use assert2::{assert, check};
use library_domain::{Isbn, IsbnError};

#[test]
fn hyphens_and_spaces_do_not_change_the_number() {
    let with_hyphens = "978-0-306-40615-7".parse::<Isbn>();
    let with_spaces = "978 0 306 40615 7".parse::<Isbn>();

    assert!(let Ok(hyphenated) = with_hyphens);
    check!(let Ok(spaced) = with_spaces && spaced == hyphenated);
    check!(hyphenated.to_string() == "9780306406157");
}

#[test]
fn a_wrong_check_digit_is_refused() {
    let result = "978-0-306-40615-8".parse::<Isbn>();

    assert!(let Err(IsbnError::Checksum) = result);
}

#[test]
fn a_number_that_is_too_short_is_refused() {
    let result = "978-0-306-4061".parse::<Isbn>();

    assert!(let Err(IsbnError::Length { found: 11 }) = result);
}

#[test]
fn a_letter_is_refused() {
    let result = "978-0-306-4061X-7".parse::<Isbn>();

    assert!(let Err(IsbnError::NotADigit('X')) = result);
}

#[test]
fn a_number_outside_the_book_range_is_refused() {
    let result = "9771234567003".parse::<Isbn>();

    assert!(let Err(IsbnError::Prefix) = result);
}
FILE_28_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/lending.rs <<'FILE_29_END'
use assert2::{assert, check};
use library_domain::{
    BorrowError, Cents, Event, LendRefusal, Library, NotBorrowed, ReturnError,
};

use crate::support::{CLRS, day, isbn, library_with_copies, member};

/// Member 1 borrows on day 0 and the library moves to `return_day`.
fn library_with_loan_on_day(return_day: u64) -> Library {
    let mut library = library_with_copies(1);
    library.borrow(member(1), isbn(CLRS)).unwrap();
    library.advance_to(day(return_day)).unwrap();
    library
}

#[test]
fn a_copy_is_lent_for_21_days() {
    let mut sut = library_with_copies(2);

    let result = sut.borrow(member(1), isbn(CLRS));

    assert!(let Ok(loan) = result);
    check!(loan.due_on() == day(21));
    check!(sut.book(isbn(CLRS)).unwrap().copies_on_shelf() == 1);
}

#[test]
fn nobody_can_borrow_when_every_copy_is_out() {
    let mut sut = library_with_copies(1);
    sut.borrow(member(1), isbn(CLRS)).unwrap();

    let result = sut.borrow(member(2), isbn(CLRS));

    assert!(let Err(BorrowError::Refused(LendRefusal::NoCopyAvailable)) = result);
}

#[test]
fn a_member_cannot_borrow_a_second_copy_of_the_same_book() {
    let mut sut = library_with_copies(2);
    sut.borrow(member(1), isbn(CLRS)).unwrap();

    let result = sut.borrow(member(1), isbn(CLRS));

    assert!(let Err(BorrowError::Refused(LendRefusal::AlreadyBorrowed)) = result);
}

#[test]
fn a_copy_returned_on_the_due_day_costs_nothing() {
    let mut sut = library_with_loan_on_day(21);

    let result = sut.return_copy(member(1), isbn(CLRS));

    let returned = Event::Returned {
        member: member(1),
        isbn: isbn(CLRS),
        fine: Cents::ZERO,
    };
    assert!(let Ok(events) = result);
    check!(events == [returned]);
    check!(sut.member(member(1)).unwrap().fines_due() == Cents::ZERO);
    check!(sut.book(isbn(CLRS)).unwrap().copies_on_shelf() == 1);
}

#[test]
fn each_day_after_the_due_date_costs_10_cents() {
    let mut sut = library_with_loan_on_day(24);

    let result = sut.return_copy(member(1), isbn(CLRS));

    let returned = Event::Returned {
        member: member(1),
        isbn: isbn(CLRS),
        fine: Cents::from_cents(30),
    };
    assert!(let Ok(events) = result);
    check!(events == [returned]);
    check!(sut.member(member(1)).unwrap().fines_due() == Cents::from_cents(30));
}

#[test]
fn a_returned_copy_can_be_borrowed_again() {
    let mut sut = library_with_loan_on_day(5);
    sut.return_copy(member(1), isbn(CLRS)).unwrap();

    let result = sut.borrow(member(2), isbn(CLRS));

    assert!(let Ok(loan) = result);
    check!(loan.due_on() == day(26));
}

#[test]
fn returning_a_copy_that_was_never_borrowed_is_refused() {
    let mut sut = library_with_copies(1);

    let result = sut.return_copy(member(1), isbn(CLRS));

    let expected = NotBorrowed {
        member: member(1),
        isbn: isbn(CLRS),
    };
    assert!(let Err(ReturnError::NotBorrowed(refusal)) = result);
    check!(refusal == expected);
}

#[test]
fn fines_pile_up_over_several_late_returns() {
    let mut sut = library_with_loan_on_day(22);
    sut.return_copy(member(1), isbn(CLRS)).unwrap();
    sut.borrow(member(1), isbn(CLRS)).unwrap();
    sut.advance_to(day(22 + 21 + 2)).unwrap();

    sut.return_copy(member(1), isbn(CLRS)).unwrap();

    check!(sut.member(member(1)).unwrap().fines_due() == Cents::from_cents(30));
}
FILE_29_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/main.rs <<'FILE_30_END'
#![allow(
    clippy::unwrap_used,
    clippy::expect_used,
    reason = "helpers of an integration test crate are not covered by \
              allow-unwrap-in-tests; a failing unwrap is a failing test"
)]

mod catalog;
mod fines;
mod isbn;
mod lending;
mod money;
mod reservations;
mod support;
FILE_30_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/money.rs <<'FILE_31_END'
use assert2::assert;
use library_domain::Cents;

#[test]
fn whole_dollars_are_shown_with_two_decimals() {
    let sut = Cents::from_cents(500);

    let shown = sut.to_string();

    assert!(shown == "$5.00");
}

#[test]
fn less_than_a_dollar_keeps_the_leading_zero() {
    let sut = Cents::from_cents(7);

    let shown = sut.to_string();

    assert!(shown == "$0.07");
}
FILE_31_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/reservations.rs <<'FILE_32_END'
use std::num::NonZeroUsize;

use assert2::{assert, check};
use library_domain::{
    BorrowError, Cents, ClockWentBack, Event, LendRefusal, Library,
    ReserveError, ReserveRefusal,
};

use crate::support::{CLRS, day, isbn, library_with_copies, member};

/// One copy, borrowed by member 1 on day 0, with members 2 and 3 queued in
/// that order.
fn library_with_two_members_waiting() -> Library {
    let mut library = library_with_copies(1);
    library.borrow(member(1), isbn(CLRS)).unwrap();
    library.reserve(member(2), isbn(CLRS)).unwrap();
    library.reserve(member(3), isbn(CLRS)).unwrap();
    library
}

/// As above, and member 1 has returned the copy on day 0: it is held for
/// member 2 until day 3.
fn library_with_copy_held_for_member_two() -> Library {
    let mut library = library_with_two_members_waiting();
    library.return_copy(member(1), isbn(CLRS)).unwrap();
    library
}

fn held(member_id: u64, lapses_on: u64) -> Event {
    Event::CopyHeld {
        member: member(member_id),
        isbn: isbn(CLRS),
        lapses_on: day(lapses_on),
    }
}

fn lapsed(member_id: u64) -> Event {
    Event::HoldLapsed {
        member: member(member_id),
        isbn: isbn(CLRS),
    }
}

#[test]
fn a_reservation_is_refused_while_a_copy_is_on_the_shelf() {
    let mut sut = library_with_copies(1);

    let result = sut.reserve(member(1), isbn(CLRS));

    assert!(let Err(ReserveError::Refused(ReserveRefusal::CopyOnShelf)) = result);
}

#[test]
fn reservations_are_queued_in_order_of_arrival() {
    let mut sut = library_with_copies(1);
    sut.borrow(member(1), isbn(CLRS)).unwrap();
    sut.reserve(member(2), isbn(CLRS)).unwrap();

    let result = sut.reserve(member(3), isbn(CLRS));

    assert!(let Ok(position) = result);
    check!(position == NonZeroUsize::new(2).unwrap());
    let queue: Vec<_> = sut.book(isbn(CLRS)).unwrap().queue().collect();
    check!(queue == [member(2), member(3)]);
}

#[test]
fn a_member_cannot_queue_twice() {
    let mut sut = library_with_two_members_waiting();

    let result = sut.reserve(member(2), isbn(CLRS));

    assert!(let Err(ReserveError::Refused(ReserveRefusal::AlreadyQueued)) = result);
}

#[test]
fn a_borrower_cannot_queue_for_the_same_book() {
    let mut sut = library_with_two_members_waiting();

    let result = sut.reserve(member(1), isbn(CLRS));

    assert!(let Err(ReserveError::Refused(ReserveRefusal::AlreadyBorrowed)) = result);
}

#[test]
fn a_member_with_a_held_copy_cannot_queue_again() {
    let mut sut = library_with_copy_held_for_member_two();

    let result = sut.reserve(member(2), isbn(CLRS));

    assert!(let Err(ReserveError::Refused(ReserveRefusal::AlreadyHolding)) = result);
}

#[test]
fn a_returned_copy_is_held_for_the_first_member_in_the_queue() {
    let mut sut = library_with_two_members_waiting();

    let result = sut.return_copy(member(1), isbn(CLRS));

    assert!(let Ok(events) = result);
    let returned = Event::Returned {
        member: member(1),
        isbn: isbn(CLRS),
        fine: Cents::ZERO,
    };
    check!(events == [returned, held(2, 3)]);
    let book = sut.book(isbn(CLRS)).unwrap();
    check!(book.copies_on_shelf() == 0);
    check!(book.queue().collect::<Vec<_>>() == [member(3)]);
}

#[test]
fn a_held_copy_cannot_be_borrowed_by_anyone_else() {
    let mut sut = library_with_copy_held_for_member_two();

    let result = sut.borrow(member(3), isbn(CLRS));

    assert!(let Err(BorrowError::Refused(LendRefusal::NoCopyAvailable)) = result);
}

#[test]
fn the_member_a_copy_is_held_for_can_borrow_it() {
    let mut sut = library_with_copy_held_for_member_two();
    sut.advance_to(day(2)).unwrap();

    let result = sut.borrow(member(2), isbn(CLRS));

    assert!(let Ok(loan) = result);
    check!(loan.due_on() == day(23));
    check!(sut.book(isbn(CLRS)).unwrap().holds().is_empty());
}

#[test]
fn a_hold_is_still_valid_on_the_day_before_it_lapses() {
    let mut sut = library_with_copy_held_for_member_two();

    let result = sut.advance_to(day(2));

    assert!(let Ok(events) = result);
    check!(events.is_empty());
}

#[test]
fn a_hold_lapses_after_three_days_and_the_copy_goes_to_the_next_member() {
    let mut sut = library_with_copy_held_for_member_two();

    let result = sut.advance_to(day(3));

    assert!(let Ok(events) = result);
    check!(events == [lapsed(2), held(3, 6)]);
    let book = sut.book(isbn(CLRS)).unwrap();
    check!(book.holds().len() == 1);
    check!(book.queue().next().is_none());
}

#[test]
fn a_lapsed_hold_with_nobody_waiting_puts_the_copy_back_on_the_shelf() {
    let mut sut = library_with_copies(1);
    sut.borrow(member(1), isbn(CLRS)).unwrap();
    sut.reserve(member(2), isbn(CLRS)).unwrap();
    sut.return_copy(member(1), isbn(CLRS)).unwrap();

    let result = sut.advance_to(day(3));

    assert!(let Ok(events) = result);
    check!(events == [lapsed(2)]);
    check!(sut.book(isbn(CLRS)).unwrap().copies_on_shelf() == 1);
}

#[test]
fn holds_that_lapse_during_a_long_gap_pass_on_from_the_day_they_lapsed() {
    let mut sut = library_with_copy_held_for_member_two();

    let result = sut.advance_to(day(10));

    assert!(let Ok(events) = result);
    check!(events == [lapsed(2), held(3, 6), lapsed(3)]);
    check!(sut.book(isbn(CLRS)).unwrap().copies_on_shelf() == 1);
}

#[test]
fn advancing_to_the_same_day_again_changes_nothing() {
    let mut sut = library_with_copy_held_for_member_two();
    sut.advance_to(day(3)).unwrap();

    let result = sut.advance_to(day(3));

    assert!(let Ok(events) = result);
    check!(events.is_empty());
}

#[test]
fn the_calendar_cannot_go_back() {
    let mut sut = library_with_copies(1);
    sut.advance_to(day(5)).unwrap();

    let result = sut.advance_to(day(4));

    let expected = ClockWentBack {
        today: day(5),
        requested: day(4),
    };
    assert!(let Err(refusal) = result);
    check!(refusal == expected);
    check!(sut.today() == day(5));
}
FILE_32_END

mkdir -p domain/tests/integration_tests

cat > domain/tests/integration_tests/support.rs <<'FILE_33_END'
use std::num::NonZeroUsize;

use chrono::{Days, NaiveDate};
use library_domain::{Isbn, Library, MemberId};

pub(crate) const CLRS: &str = "978-0-262-03384-8";
pub(crate) const EFFECTIVE_JAVA: &str = "978-0-13-468599-1";

/// Day 0 is a fixed date; `day(21)` is three weeks later.
pub(crate) fn day(offset: u64) -> NaiveDate {
    NaiveDate::from_ymd_opt(2026, 1, 1).unwrap() + Days::new(offset)
}

pub(crate) fn isbn(raw: &str) -> Isbn {
    raw.parse().unwrap()
}

pub(crate) fn member(id: u64) -> MemberId {
    MemberId::from(id)
}

/// A library on day 0 with members 1, 2 and 3 and one book, `CLRS`, that
/// has the given number of copies.
pub(crate) fn library_with_copies(copies: usize) -> Library {
    let mut library = Library::new(day(0));
    let copies = NonZeroUsize::new(copies).unwrap();
    let title = "Introduction to Algorithms".parse().unwrap();
    library.add_book(isbn(CLRS), title, copies).unwrap();
    for id in [1, 2, 3] {
        let name = format!("Member {id}").parse().unwrap();
        library.register_member(member(id), name).unwrap();
    }
    library
}
FILE_33_END

mkdir -p src

cat > src/main.rs <<'FILE_34_END'
//! The binary of the library. The shell (storage, HTTP) comes later.

#[allow(
    clippy::missing_const_for_fn,
    reason = "`main` cannot be `const`; clippy suggests it only while the body is empty"
)]
fn main() {}
FILE_34_END

chmod +x ci/*.sh
cargo generate-lockfile --offline > /dev/null 2>&1 || true
