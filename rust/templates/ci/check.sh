#!/usr/bin/env sh
set -eu

# Needs cargo-deny, cargo-hack, cargo-modules, cargo-playbook, cargo-shear
# and jq:
#     cargo install --locked cargo-deny cargo-hack cargo-modules cargo-shear
#     cargo install --locked --git https://github.com/niktimf/cargo-playbook --tag v0.2.0
#     apt-get install jq    # or: brew install jq

# One full run at a time in a repository, all its worktrees included: two of
# them slow each other down until tests with deadlines fail. The plugin hook
# takes the same lock. A helper process holds it for as long as this script
# lives, so a process that the tests leave behind cannot keep it. lockf comes
# with macOS, flock with Linux.
repository=$(git rev-parse --path-format=absolute --git-common-dir) || repository=
hold='lockf -k'
command -v lockf > /dev/null || hold='flock -o'
answer=$(mktemp)
{
    $hold "${repository:-/none}/rust-playbook-check" sh -c \
        'echo held > "$1"; while kill -0 "$2"; do sleep 1; done' \
        - "$answer" "$$" || echo failed > "$answer"
} > /dev/null 2>&1 &
polls=0
until [ -s "$answer" ]; do
    if [ "$polls" -eq 5 ]; then
        echo "waiting for another check of this repository" >&2
    fi
    polls=$((polls + 1))
    sleep 0.2
done
if [ "$(cat "$answer")" = failed ]; then
    echo "warning: the checks run without a lock" >&2
fi
rm -f "$answer"

# The last line of the script turns this mark into the mark of a passed run,
# with the time of its start: the plugin hook does not check again what has
# not changed since then.
mkdir -p target
touch target/rust-playbook-started

cargo fmt --all --check
cargo clippy --workspace --all-targets --all-features --locked -- -D warnings
cargo test --workspace --locked
# Every crate on its own, with each of its features alone. The commands above
# build the whole workspace at once, and a crate that forgot to turn on a
# feature of a dependency gets it from its neighbor. No --all-targets here:
# dev-dependencies turn features on too. The plugin hook leaves this step out,
# it builds a crate once for every feature.
cargo hack clippy --workspace --each-feature --locked -- -D warnings
# The tests once more, one crate at a time. `cargo test --workspace` adds up
# the features of all the crates, and a release is built with -p: a crate that
# forgot a feature which changes behavior (float_roundtrip of serde_json)
# passes above and fails here. The plugin hook leaves this step out too.
cargo hack test --workspace --locked
# Broken intra-doc links and other rustdoc lints fire only when the docs are
# built; private items are included because applications document them too.
RUSTDOCFLAGS="-D warnings" cargo doc --workspace --no-deps --document-private-items --locked
cargo deny --locked check
# Dependencies that nothing uses, those of the tests too. It does not see code
# made by a macro: such a crate goes to [package.metadata.cargo-shear] ignored.
cargo shear --locked

# A tool with its own Cargo.lock (a generator, a bench rig, fuzz/) is no
# member of the workspace, and the commands above do not see it. --locked also
# fails when the lock is behind the manifest. cargo-deny takes the deny.toml
# of the root unless the tool has its own. The plugin hook leaves this out.
# The list is read first: in a pipe a failed git gives an empty loop and
# status 0.
locks=$(git ls-files '*/Cargo.lock')
printf '%s\n' "$locks" | while IFS= read -r lock; do
    # A project without such tools has one empty line here.
    [ -n "$lock" ] || continue
    manifest="$(dirname "$lock")/Cargo.toml"
    echo "tool with its own lock: $manifest"
    cargo fmt --manifest-path "$manifest" --check
    cargo clippy --manifest-path "$manifest" --all-targets --all-features \
        --locked -- -D warnings
    # A test that reads its input must not take the rest of the list.
    cargo test --manifest-path "$manifest" --locked < /dev/null
    cargo deny --locked --manifest-path "$manifest" check
done

# The shape of the files under src/: no file over 250 code lines or with
# more than 5 items visible outside it, tests and comments not counted; a
# type declared above the first type, impl or function that uses it, a
# free function above the free function that calls it, an impl right
# after its type. A file exempts itself from a rule with a comment
# `// cargo-playbook(<rule>): <reason>`. A project changes
# a limit in [workspace.metadata.playbook] of the root Cargo.toml; the
# plugin hook runs the same command.
cargo playbook

# The crates and targets of the workspace, for the blocks below. A failed
# read stops the script here: in a pipeline the shell would not notice it.
metadata=$(mktemp)
graph=$(mktemp)
trap 'rm -f "$metadata" "$graph"' EXIT
cargo metadata --no-deps --format-version 1 --locked > "$metadata"

# No cycle between the modules of a crate: cargo-modules builds the graph
# of `use` between the modules of every lib and bin target, and tsort names
# the modules that form a cycle. The plugin hook runs the same check where
# cargo-modules is installed.
targets=$(jq -r '.packages[] | .name as $package | .targets[]
    | if any(.kind[]; . == "bin") then "\($package) --bin \(.name)"
      elif any(.kind[]; test("lib|proc-macro")) then "\($package) --lib"
      else empty end' "$metadata")
while read -r package target name; do
    [ -n "$package" ] || continue
    cargo modules dependencies \
        --package "$package" $target ${name:+"$name"} \
        --no-externs --no-sysroot --no-fns --no-types --no-traits \
        --no-owns > "$graph" < /dev/null
    # On a cycle GNU tsort fails, BSD tsort only writes to stderr.
    cycle=$(awk '$2 == "->" { gsub(/"/, ""); print $1, $3 }' "$graph" \
        | tsort 2>&1 > /dev/null) || true
    if [ -n "$cycle" ]; then
        echo "module cycle in $package $target${name:+ $name}:" >&2
        echo "$cycle" >&2
        exit 1
    fi
done <<EOF
$targets
EOF

# Crate levels, when the crates lie in crates/<level>/<name>: a crate takes
# only its own level and the levels below it (core, io, app, bin); dev holds
# development code and its binaries, takes core, io, app, bin and dev, and
# only dev-dependencies take it. Build dependencies count as ordinary ones. A
# crate outside a known level fails too. A workspace without levels skips the
# check.
levels=$(jq -r '
    def level($root):
        if startswith($root + "/crates/")
        then ltrimstr($root + "/crates/") | split("/")[0]
        else "" end;
    .workspace_root as $root
    | {core: ["core"], io: ["core", "io"], app: ["core", "io", "app"],
       bin: ["core", "io", "app", "bin"],
       dev: ["core", "io", "app", "bin", "dev"]}
        as $allowed
    | select(any(.packages[]; $allowed[.manifest_path | level($root)]))
    | .packages[] | .name as $package
    | (.manifest_path | level($root)) as $from
    | if $allowed[$from] == null
      then "\($package) is not in crates/<level>/"
      else .dependencies[]
        | select(.kind != "dev"
            and (.path // "" | startswith($root + "/crates/")))
        | (.path | level($root)) as $to
        | select($allowed[$from] | index($to) | not)
        | "\($package) (\($from)) takes \(.name) (\($to))"
      end' "$metadata")
if [ -n "$levels" ]; then
    echo "crate levels:" >&2
    echo "$levels" >&2
    exit 1
fi

# A crate in crates/core/ has its own clippy.toml and deny.toml next to its
# Cargo.toml: templates/core-clippy.toml and templates/core-deny.toml. Without
# them clippy accepts a call to the clock in the crate and cargo-deny a network
# crate among its dependencies. The plugin hook runs the same check.
crates=$(jq -r '(.workspace_root + "/crates/core/") as $core
    | .packages[].manifest_path | rtrimstr("/Cargo.toml")
    | select(startswith($core))' "$metadata")
missing=false
while IFS= read -r crate; do
    for config in clippy deny; do
        if [ -n "$crate" ] && [ ! -f "$crate/$config.toml" ]; then
            echo "${crate#"$(pwd -P)"/} has no $config.toml:" \
                "copy templates/core-$config.toml" >&2
            missing=true
        fi
    done
done <<EOF
$crates
EOF
if "$missing"; then
    exit 1
fi

# A crate with its own deny.toml next to its Cargo.toml checks the graph of
# its dependencies with it: a crate without I/O takes templates/core-deny.toml.
# The root package is checked by `cargo deny check` above.
crates=$(jq -r '.workspace_root as $root | .packages[].manifest_path
    | rtrimstr("/Cargo.toml") | select(. != $root)' "$metadata")
while IFS= read -r crate; do
    if [ -f "$crate/deny.toml" ]; then
        cargo deny --locked --manifest-path "$crate/Cargo.toml" \
            --config "$crate/deny.toml" check bans
    fi
done <<EOF
$crates
EOF

# PostgreSQL migrations that would stop the service while they wait for a
# lock or rebuild a table, or drop what the running version still reads. The
# step runs where the project has .squawk.toml (templates/squawk.toml) and
# sees a new file before `git add`. One place exempts itself with a comment
# `-- squawk-ignore <rule>`. The plugin hook leaves this step out. The version
# is pinned, the rules change between versions:
#     cargo install --locked squawk@2.77.0
if [ -f .squawk.toml ]; then
    migrations=$(git ls-files --cached --others --exclude-standard \
        'migrations/*.sql' '*/migrations/*.sql')
    # Without files squawk would wait for SQL on its standard input.
    if [ -z "$migrations" ]; then
        echo ".squawk.toml is here, but there is no migrations/*.sql" >&2
        exit 1
    fi
    printf '%s\n' "$migrations" | tr '\n' '\0' | xargs -0 squawk
fi

# Defects that show only in the whole workspace, by the rules listed in
# [workspace.metadata.korsai] of the root Cargo.toml. A place exempts itself
# with a comment `// korsai-ignore[<rule>]: <reason>`. korsai needs its own
# nightly compiler, so the step runs only where korsai is installed. The
# version is pinned, the rules change between versions:
#     rustup toolchain install nightly-2026-12-12 \
#         --component rustc-dev,llvm-tools
#     cargo +nightly-2026-12-12 install --locked korsai \
#         --git https://github.com/PfauLabs/korsai --tag v0.19.0
if command -v korsai > /dev/null; then
    korsai check . --all-features
fi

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

# Keep it last, the run has passed only here.
mv target/rust-playbook-started target/rust-playbook-passed
