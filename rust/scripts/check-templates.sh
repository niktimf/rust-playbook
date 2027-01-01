#!/usr/bin/env bash
# Self-test of templates/. Builds the fixture workspace from tests/templates
# with the templates applied and checks that:
# - rustfmt accepts the fixture under templates/rustfmt.toml;
# - clippy reports exactly the diagnostics marked in the fixture sources, and
#   nothing else. A trailing `// expect: <lint>` marks its own line; a
#   `// expect-next: <lint>` line marks the line below it, for lines ending
#   with `{` where rustfmt moves trailing comments into the block;
# - cargo-deny accepts the fixture under templates/deny.toml;
# - core-clippy.toml repeats every setting of clippy.toml;
# - reference/ uses the same lint tables, clippy.toml, rustfmt.toml,
#   deny.toml and .cargo/config.toml; reference/domain, the functional
#   core, uses core-clippy.toml and core-deny.toml;
# - reference/ffi, the crate with unsafe code, copies the lint tables with
#   unsafe_code relaxed to deny and uses cbindgen.toml.
# - ci/check.sh and CI pin the same release of cargo-playbook, the installed
#   one is that release, and no later release is tagged (without network
#   the last check is a warning);
# - cargo playbook passes on reference/ and rejects a type declared below
#   its first use; its own tests cover the rest of its rules.
# - the feature check of ci/check.sh passes on reference/ and rejects a crate
#   that builds only together with its neighbor;
# - the check of tools with their own Cargo.lock rejects a tool with an unused
#   variable, a lock behind the manifest and a banned crate, and passes on a
#   tool without them and on reference/, which has no tools;
# - the module cycle check of ci/check.sh passes on reference/ and rejects
#   two modules that use each other, and the script stops when cargo cannot
#   read the workspace;
# - the crate level check of ci/check.sh skips reference/, which has no
#   levels, passes io taking core and rejects core taking io, also as a
#   build dependency;
# - the core config check of ci/check.sh skips reference/, which has no
#   crates/core/, rejects a core crate without its own clippy.toml and
#   deny.toml and passes with both, whatever a crate of another level has;
# - where korsai is installed, it is the release ci/check.sh pins, its step
#   rejects a function nobody calls, keeps silent about a rule that the
#   template leaves out and passes without that function;
# - where squawk is installed, it is the release that ci/check.sh and CI pin,
#   and its step takes a migration without blocking statements, rejects an
#   index built without CONCURRENTLY, also in a file not yet in git, and stops
#   when there are no migrations;
# - the crate deny check of ci/check.sh passes on reference/, whose domain
#   crate has its own deny.toml, and rejects a crate whose deny.toml bans a
#   crate it takes.
# Needs cargo, git, jq, cargo-deny, cargo-hack, cargo-playbook and
# cargo-modules; korsai and squawk are optional. Exits non-zero on the first
# mismatch report.
set -euo pipefail

rust=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp -R "$rust/tests/templates/." "$work/"
cat "$work/Cargo.header.toml" "$rust/templates/cargo-workspace.toml" \
    > "$work/Cargo.toml"
rm "$work/Cargo.header.toml"
cp "$rust/templates/clippy.toml" "$rust/templates/rustfmt.toml" \
    "$rust/templates/deny.toml" "$work/"
cp "$rust/templates/core-clippy.toml" "$work/crates/fixture-core/clippy.toml"
cp "$rust/templates/core-deny.toml" "$work/crates/fixture-core/deny.toml"

status=0
cd "$work"

echo "== rustfmt"
cargo fmt --all --check || status=1

echo "== clippy"
grep -rnoE --include='*.rs' '// expect(-next)?: [a-z_:]+' crates \
    | awk -F: '{
        file = $1
        line = $2
        if ($0 ~ /expect-next:/) line += 1
        lint = $0
        sub(/^.*expect(-next)?: /, "", lint)
        print file ":" line " " lint
    }' \
    | sort > expected.txt
cargo clippy --workspace --all-targets --message-format=json --quiet \
    > clippy.json 2> clippy.err || true
jq -r '
    select(.reason == "compiler-message") | .message
    | select(.level == "warning" or .level == "error")
    | ([.spans[] | select(.is_primary)] | first) as $span
    | if $span == null then "-:0 \(.code.code // .message)"
      else "\($span.file_name):\($span.line_start) \(.code.code // .message)"
      end
' clippy.json | sort -u > actual.txt
if ! diff -u expected.txt actual.txt; then
    echo "clippy diagnostics differ from the expect markers" >&2
    status=1
fi

echo "== cargo-deny"
cargo deny --offline check bans licenses sources || status=1
cargo deny --offline --manifest-path crates/fixture-core/Cargo.toml \
    --config crates/fixture-core/deny.toml check bans || status=1

echo "== core-clippy.toml repeats every root setting"
while IFS= read -r line; do
    if ! grep -qxF -- "$line" "$rust/templates/core-clippy.toml"; then
        echo "missing in core-clippy.toml: $line" >&2
        status=1
    fi
done < <(grep -vE '^[[:space:]]*(#|$)' "$rust/templates/clippy.toml")

echo "== reference/ follows the templates"
lint_sections() {
    awk '/^\[/ { inside = ($0 ~ /^\[workspace\.lints\./) } inside' "$1"
}
diff -u <(lint_sections "$rust/templates/cargo-workspace.toml") \
    <(lint_sections "$rust/reference/Cargo.toml") || status=1
diff -u "$rust/templates/clippy.toml" "$rust/reference/clippy.toml" \
    || status=1
diff -u "$rust/templates/core-clippy.toml" \
    "$rust/reference/domain/clippy.toml" || status=1
diff -u "$rust/templates/core-deny.toml" "$rust/reference/domain/deny.toml" \
    || status=1
diff -u "$rust/templates/rustfmt.toml" "$rust/reference/rustfmt.toml" \
    || status=1
diff -u "$rust/templates/deny.toml" "$rust/reference/deny.toml" || status=1
diff -u "$rust/templates/cargo-config.toml" \
    "$rust/reference/.cargo/config.toml" || status=1

echo "== reference/ffi copies the lint tables with unsafe_code = deny"
crate_lint_sections() {
    awk '/^\[/ { inside = ($0 ~ /^\[lints\./) } inside' "$1"
}
diff -u \
    <(lint_sections "$rust/templates/cargo-workspace.toml" \
        | sed -e 's/^\[workspace\.lints\./[lints./' \
            -e 's/^unsafe_code = "forbid"$/unsafe_code = "deny"/' \
            -e '/^$/d') \
    <(crate_lint_sections "$rust/reference/ffi/Cargo.toml" | sed '/^$/d') \
    || status=1
diff -u "$rust/templates/cbindgen.toml" "$rust/reference/ffi/cbindgen.toml" \
    || status=1

echo "== cargo-playbook release"
# A finding about the tool holds for one release: the pin, the installed
# tool and the latest tag of its repository have to be the same.
check_sh="$rust/templates/ci/check.sh"
repo=$(sed -n 's/.*cargo install .*--git \(https:[^ ]*\) .*/\1/p' "$check_sh")
pinned=$(sed -n '/cargo-playbook/s/.*--tag \(v[0-9.]*\).*/\1/p' \
    "$check_sh")
if [ -z "$pinned" ] || [ -z "$repo" ]; then
    echo "ci/check.sh does not install cargo-playbook with --git and --tag" >&2
    exit 1
fi
ci_pinned=$(sed -n 's/.*--tag \(v[0-9.]*\).*/\1/p' \
    "$rust/../.github/workflows/ci.yml")
installed=v$(cargo playbook --version | cut -d ' ' -f 2)
if [ "$ci_pinned" != "$pinned" ]; then
    echo "CI installs cargo-playbook $ci_pinned, ci/check.sh pins $pinned" >&2
    status=1
fi
if [ "$installed" != "$pinned" ]; then
    echo "cargo-playbook $installed is installed, ci/check.sh pins $pinned" >&2
    status=1
fi
if latest=$(git ls-remote --tags --refs "$repo" 2> /dev/null \
        | sed -n 's|.*refs/tags/\(v[0-9.]*\)$|\1|p' | sort -V | tail -n 1) \
        && [ -n "$latest" ]; then
    if [ "$latest" != "$pinned" ]; then
        echo "cargo-playbook $latest is released, the playbook pins $pinned:" \
            "move ci/check.sh, CI and the markers to it" >&2
        status=1
    fi
else
    echo "warning: no tags from $repo, the latest release is not checked" >&2
fi

echo "== cargo playbook"
cargo playbook --root "$rust/reference" > /dev/null || status=1
mkdir -p "$work/order/src"
cat > "$work/order/src/late.rs" <<'RUST'
pub struct Invoice;

impl Invoice {
    pub fn total(&self) -> Result<u64, TotalError> {
        Err(TotalError)
    }
}

pub struct TotalError;
RUST
if cargo playbook --root "$work/order" > /dev/null; then
    echo "cargo playbook accepted a type declared below its first use" >&2
    status=1
fi

# block FROM TO: a block of ci/check.sh itself, from the comment FROM to the
# line TO, after the lines that read the workspace for all the blocks.
block() {
    sed -n '/^# The crates and targets of the workspace/,/^cargo metadata/p' \
        "$check_sh"
    sed -n "\\|^# $1|,/^$2\$/p" "$check_sh"
}

echo "== features"
sed -n '/^# Every crate on its own/,/^cargo hack/p' "$check_sh" \
    > "$work/features.sh"
(cd "$rust/reference" && sh -eu "$work/features.sh" 2> /dev/null) || status=1
features="$work/features/crates"
mkdir -p "$features/link/src" "$features/client/src" "$features/server/src"
printf '%s\n' '[workspace]' 'members = ["crates/*"]' 'resolver = "3"' \
    > "$work/features/Cargo.toml"
printf '%s\n' '[package]' 'name = "link"' 'edition = "2024"' '' \
    '[features]' 'client = []' 'server = []' > "$features/link/Cargo.toml"
for side in client server; do
    printf '%s\n' '[package]' "name = \"$side\"" 'edition = "2024"' '' \
        '[dependencies]' \
        "link = { path = \"../link\", features = [\"$side\"] }" \
        > "$features/$side/Cargo.toml"
    echo "fn main() { println!(\"{}\", link::$side()); }" \
        > "$features/$side/src/main.rs"
done
# link WHO: both sides call port(), which exists under the condition WHO.
link() {
    printf '%s\n' '#[cfg(feature = "client")]' \
        'pub fn client() -> u16 { port() }' '#[cfg(feature = "server")]' \
        'pub fn server() -> u16 { port() }' "#[cfg($1)]" \
        'fn port() -> u16 { 443 }' > "$features/link/src/lib.rs"
}
link 'feature = "server"'
if ! (cd "$work/features" && cargo generate-lockfile --offline --quiet \
        && cargo clippy --workspace --all-features --locked --quiet \
            -- -D warnings); then
    echo "the crates of the feature check do not build together" >&2
    status=1
fi
if (cd "$work/features" && sh -eu "$work/features.sh" \
        2> "$work/features.err"); then
    echo "the feature check accepted a crate that does not build alone" >&2
    status=1
elif ! grep -q 'cannot find function `port`' "$work/features.err"; then
    echo "the feature check failed without naming the function:" >&2
    cat "$work/features.err" >&2
    status=1
fi
link 'any(feature = "client", feature = "server")'
if ! (cd "$work/features" && sh -eu "$work/features.sh" \
        2> "$work/features.err"); then
    echo "the feature check rejected crates that build alone:" >&2
    cat "$work/features.err" >&2
    status=1
fi

echo "== tests of every crate alone"
sed -n '/^# The tests once more/,/^cargo hack test/p' "$check_sh" \
    > "$work/alone.sh"
alone="$work/alone/crates"
mkdir -p "$alone/rule/src" "$alone/shop/src" "$alone/stand/src"
printf '%s\n' '[workspace]' 'members = ["crates/*"]' 'resolver = "3"' \
    > "$work/alone/Cargo.toml"
printf '%s\n' '[package]' 'name = "rule"' 'edition = "2024"' '' \
    '[features]' 'strict = []' > "$alone/rule/Cargo.toml"
echo 'pub fn limit() -> u8 { if cfg!(feature = "strict") { 5 } else { 0 } }' \
    > "$alone/rule/src/lib.rs"
# user CRATE FEATURES: a crate that takes rule with these features.
user() {
    printf '%s\n' '[package]' "name = \"$1\"" 'edition = "2024"' '' \
        '[dependencies]' \
        "rule = { path = \"../rule\", features = [$2] }" \
        > "$alone/$1/Cargo.toml"
}
user shop ''
user stand '"strict"'
echo 'pub fn stand() -> u8 { rule::limit() }' > "$alone/stand/src/lib.rs"
printf '%s\n' 'pub fn shop() -> u8 { rule::limit() }' \
    '#[test]' 'fn keeps_the_limit() { assert_eq!(shop(), 5); }' \
    > "$alone/shop/src/lib.rs"
if ! (cd "$work/alone" && cargo generate-lockfile --offline --quiet \
        && cargo test --workspace --locked --quiet > /dev/null 2>&1); then
    echo "the crates of the test check do not pass together" >&2
    status=1
fi
if (cd "$work/alone" && sh -eu "$work/alone.sh" \
        > "$work/alone.out" 2>&1); then
    echo "the test check accepted a crate that fails alone" >&2
    status=1
elif ! grep -q 'keeps_the_limit ... FAILED' "$work/alone.out"; then
    echo "the test check failed without naming the test:" >&2
    cat "$work/alone.out" >&2
    status=1
fi
user shop '"strict"'
if ! (cd "$work/alone" && sh -eu "$work/alone.sh" \
        > "$work/alone.out" 2>&1); then
    echo "the test check rejected crates that pass alone:" >&2
    cat "$work/alone.out" >&2
    status=1
fi

echo "== tools with their own Cargo.lock"
sed -n '/^# A tool with its own Cargo.lock/,/^done$/p' "$check_sh" \
    > "$work/tools.sh"
(cd "$rust/reference" && sh -eu "$work/tools.sh") || status=1
tool="$work/tools/gen"
mkdir -p "$tool/src"
cp "$rust/templates/deny.toml" "$work/tools/"
tool_manifest() {
    printf '%s\n' '[package]' 'name = "gen"' "version = \"$1\"" \
        'edition = "2024"' 'publish = false' '' '[workspace]' \
        > "$tool/Cargo.toml"
}
tool_manifest 0.1.0
echo 'fn main() {}' > "$tool/src/main.rs"
(cd "$tool" && cargo generate-lockfile --offline --quiet)
git -C "$work/tools" init --quiet
git -C "$work/tools" add gen
tools_check() {
    (cd "$work/tools" && CARGO_NET_OFFLINE=true sh -eu "$work/tools.sh") \
        > "$work/tools.out" 2>&1
}
# rejects WHAT TEXT: the check fails and its output has TEXT.
rejects() {
    if tools_check; then
        echo "the check of tools accepted $1" >&2
        status=1
    elif ! grep -q "$2" "$work/tools.out"; then
        echo "the check of tools failed for another reason than $1:" >&2
        cat "$work/tools.out" >&2
        status=1
    fi
}
if ! tools_check || ! grep -q 'gen/Cargo.toml' "$work/tools.out"; then
    echo "the check of tools rejected or missed a clean tool:" >&2
    cat "$work/tools.out" >&2
    status=1
fi
printf '%s\n' 'fn main() {' '    let forgotten = 1;' '}' > "$tool/src/main.rs"
rejects "an unused variable" 'unused variable: `forgotten`'
echo 'fn main() {}' > "$tool/src/main.rs"
tool_manifest 0.2.0
rejects "a lock behind the manifest" '\-\-locked'
tool_manifest 0.1.0
printf '%s\n' '[bans]' 'deny = [{ crate = "gen", reason = "probe" }]' \
    > "$tool/deny.toml"
rejects "a crate banned by the deny.toml of the tool" 'gen.*banned'

echo "== module cycles"
block 'No cycle between the modules' EOF > "$work/cycles.sh"
(cd "$rust/reference" && sh -eu "$work/cycles.sh") || status=1
# Its own workspace: `cargo new` would add it to the members of the fixture.
mkdir -p "$work/cycle/src"
printf '%s\n' '[package]' 'name = "cycle"' 'edition = "2024"' '' \
    '[workspace]' > "$work/cycle/Cargo.toml"
printf '%s\n' 'mod rule;' 'mod store;' > "$work/cycle/src/lib.rs"
printf '%s\n' 'use crate::store::Store;' \
    'pub(crate) struct Rule(pub(crate) Store);' > "$work/cycle/src/rule.rs"
printf '%s\n' 'use crate::rule::Rule;' 'pub(crate) struct Store;' \
    'pub(crate) const fn add(_rule: &Rule) {}' > "$work/cycle/src/store.rs"
if (cd "$work/cycle" && sh -eu "$work/cycles.sh" 2> "$work/cycles.err"); then
    echo "the module cycle check accepted two modules that use each other" >&2
    status=1
elif ! grep -q 'cycle::store' "$work/cycles.err" \
    || ! grep -q 'cycle::rule' "$work/cycles.err"; then
    echo "the module cycle check failed without naming the cycle:" >&2
    cat "$work/cycles.err" >&2
    status=1
fi

mkdir "$work/broken"
echo '[package' > "$work/broken/Cargo.toml"
if (cd "$work/broken" && sh -eu "$work/cycles.sh" 2> /dev/null); then
    echo "ci/check.sh went on after cargo metadata had failed" >&2
    status=1
fi

echo "== crate levels"
block 'Crate levels' fi > "$work/levels.sh"
(cd "$rust/reference" && sh -eu "$work/levels.sh") || status=1
levels="$work/levels/crates"
mkdir -p "$levels/core/rules/src" "$levels/io/store/src"
touch "$levels/core/rules/src/lib.rs" "$levels/io/store/src/lib.rs"
printf '%s\n' '[workspace]' 'members = ["crates/*/*"]' 'resolver = "3"' \
    > "$work/levels/Cargo.toml"
manifest() {
    printf '%s\n' '[package]' "name = \"levels-$1\"" 'edition = "2024"' \
        '' '[dependencies]' ${2:+"levels-$2 = { path = \"../../$3\" }"}
}
manifest core-rules > "$levels/core/rules/Cargo.toml"
manifest io-store core-rules core/rules > "$levels/io/store/Cargo.toml"
if ! (cd "$work/levels" && cargo generate-lockfile --offline --quiet \
        && sh -eu "$work/levels.sh"); then
    echo "the crate level check rejected io taking core" >&2
    status=1
fi
manifest io-store > "$levels/io/store/Cargo.toml"
# The last kind stays: the checks below need core taking io.
for kind in build-dependencies dependencies; do
    manifest core-rules io-store io/store \
        | sed "s/^\[dependencies\]/[$kind]/" > "$levels/core/rules/Cargo.toml"
    if (cd "$work/levels" && cargo generate-lockfile --offline --quiet \
            && sh -eu "$work/levels.sh" 2> "$work/levels.err"); then
        echo "the crate level check accepted core taking io in $kind" >&2
        status=1
    elif ! grep -q 'levels-core-rules (core) takes levels-io-store (io)' \
            "$work/levels.err"; then
        echo "the crate level check failed without naming the crates:" >&2
        cat "$work/levels.err" >&2
        status=1
    fi
done

echo "== core configs"
block 'A crate in crates/core/' fi > "$work/core-configs.sh"
(cd "$rust/reference" && sh -eu "$work/core-configs.sh") || status=1
if (cd "$work/levels" && sh -eu "$work/core-configs.sh" \
        2> "$work/core-configs.err"); then
    echo "the core config check accepted a core crate without configs" >&2
    status=1
fi
for config in clippy deny; do
    echo "crates/core/rules has no $config.toml:" \
        "copy templates/core-$config.toml"
done > "$work/core-configs.expected"
diff -u "$work/core-configs.expected" "$work/core-configs.err" || status=1
cp "$rust/templates/core-clippy.toml" "$levels/core/rules/clippy.toml"
cp "$rust/templates/core-deny.toml" "$levels/core/rules/deny.toml"
if ! (cd "$work/levels" && sh -eu "$work/core-configs.sh"); then
    echo "the core config check rejected a core crate with both configs" >&2
    status=1
fi

echo "== crate deny.toml"
block 'A crate with its own deny.toml' EOF > "$work/crate-deny.sh"
# cargo-deny reads the crates of every platform, and a clean machine has none
# of them. With all of them downloaded the fetch needs no network.
(cd "$rust/reference" && cargo fetch --locked --quiet \
    && CARGO_NET_OFFLINE=true sh -eu "$work/crate-deny.sh") || status=1
printf '%s\n' '[bans]' \
    'deny = [{ crate = "levels-io-store", reason = "core takes no io" }]' \
    > "$levels/core/rules/deny.toml"
if (cd "$work/levels" && CARGO_NET_OFFLINE=true \
        sh -eu "$work/crate-deny.sh" 2> "$work/crate-deny.err"); then
    echo "the crate deny check accepted a banned crate" >&2
    status=1
elif ! grep -q 'levels-io-store' "$work/crate-deny.err"; then
    echo "the crate deny check failed without naming the crate:" >&2
    cat "$work/crate-deny.err" >&2
    status=1
fi

echo "== paths of other crates in clippy.toml"
# Without allow-invalid clippy warns when a feature leaves the path out.
if grep -n 'path = "' "$rust/templates/clippy.toml" \
        "$rust/templates/core-clippy.toml" \
    | grep -v 'path = "std::' | grep -v 'allow-invalid = true'; then
    echo "these entries need allow-invalid = true" >&2
    status=1
fi

echo "== lock"
# The block of ci/check.sh, then a run that notes when it starts and ends.
{
    echo 'set -eu'
    sed -n '/^# One full run at a time/,/^rm -f "$answer"$/p' "$check_sh"
    echo 'echo "start $1" >> "$LOG"; sleep "$2"; echo "end $1" >> "$LOG"'
    echo 'sleep 30 > /dev/null 2>&1 & echo $! >> "$LEFT"'
} > "$work/lock.sh"
git -c init.defaultBranch=main init --quiet "$work/lock"
git -C "$work/lock" -c user.name=test -c user.email=test@example.test \
    commit --quiet --no-verify --allow-empty --message init
git -C "$work/lock" worktree add --quiet --detach "$work/lock-neighbor"
export LOG="$work/lock.log" LEFT="$work/lock.left"
(cd "$work/lock" && sh "$work/lock.sh" first 2) &
until grep -qs 'start first' "$LOG"; do sleep 0.1; done
# The first run leaves a process behind, the second must not wait for it.
(cd "$work/lock-neighbor" && sh "$work/lock.sh" second 0 \
    2> "$work/lock.err") || status=1
if ! kill -0 "$(head -n 1 "$LEFT")" 2> /dev/null; then
    echo "the lock was kept by a process that the first run left" >&2
    status=1
fi
wait
if [ "$(tr '\n' ' ' < "$LOG")" != "start first end first start second end second " ]
then
    echo "two runs in one repository did not wait for each other:" >&2
    cat "$LOG" >&2
    status=1
fi
if ! grep -q 'waiting for another check' "$work/lock.err"; then
    echo "the second run did not say that it waits" >&2
    status=1
fi
# Without git there is nothing to lock, the checks still run.
if ! (cd "$work" && GIT_DIR="$work/none" sh "$work/lock.sh" bare 0 \
        2> "$work/lock.err") \
    || ! grep -q 'without a lock' "$work/lock.err"; then
    echo "a run outside git did not go on without a lock" >&2
    status=1
fi
xargs kill < "$LEFT" 2> /dev/null
# The hook has to take the lock and read the mark under the same names.
for name in /rust-playbook-check target/rust-playbook-passed; do
    if ! grep -qF "$name" "$check_sh" \
        || ! grep -qF "$name" "$rust/hooks/rust-hook.sh"; then
        echo "the hook and ci/check.sh do not share $name" >&2
        status=1
    fi
done
# Only a run that got to its last line leaves the mark, dated by its start.
if [ "$(tail -n 1 "$check_sh")" \
    != 'mv target/rust-playbook-started target/rust-playbook-passed' ]; then
    echo "ci/check.sh does not end with the mark of a passed run" >&2
    status=1
fi

echo "== korsai"
if command -v korsai > /dev/null; then
    pinned=$(sed -n '/korsai/s/.*--tag v\([0-9.]*\).*/\1/p' "$check_sh")
    installed=$(korsai --version | cut -d ' ' -f 2)
    if [ "$installed" != "$pinned" ]; then
        echo "korsai $installed is installed, ci/check.sh pins $pinned" >&2
        status=1
    fi
    sed -n '/^# Defects that show only/,/^fi$/p' "$check_sh" \
        > "$work/korsai.sh"
    mkdir -p "$work/korsai/src"
    {
        printf '%s\n' '[package]' 'name = "orders"' 'edition = "2024"' \
            'publish = false' '' '[workspace]' ''
        awk '/^\[/ { inside = ($0 == "[workspace.metadata.korsai]") } inside' \
            "$rust/templates/cargo-workspace.toml"
    } > "$work/korsai/Cargo.toml"
    # `true` in the call breaks bool-literal-argument, a rule left out.
    printf '%s\n' 'fn main() { println!("{}", orders::price(true)); }' \
        > "$work/korsai/src/main.rs"
    price='pub fn price(sale: bool) -> u32 { if sale { 1 } else { 2 } }'
    printf '%s\n' "$price" 'pub fn forgotten() -> u32 { 7 }' \
        > "$work/korsai/src/lib.rs"
    if (cd "$work/korsai" && sh -eu "$work/korsai.sh" \
            > "$work/korsai.out" 2>&1); then
        echo "korsai accepted a function nobody calls" >&2
        status=1
    elif ! grep -q 'unwired-code.*forgotten' "$work/korsai.out" \
        || grep -q 'bool-literal-argument' "$work/korsai.out"; then
        echo "korsai did not report exactly the function nobody calls:" >&2
        cat "$work/korsai.out" >&2
        status=1
    fi
    printf '%s\n' "$price" > "$work/korsai/src/lib.rs"
    if ! (cd "$work/korsai" && sh -eu "$work/korsai.sh" \
            > "$work/korsai.out" 2>&1); then
        echo "korsai rejected a workspace without defects:" >&2
        cat "$work/korsai.out" >&2
        status=1
    fi
else
    echo "warning: korsai is not installed, its step is not checked" >&2
fi

echo "== squawk"
pinned=$(sed -n 's/.*cargo install --locked squawk@\([0-9.]*\).*/\1/p' \
    "$check_sh")
ci_pinned=$(sed -n 's/.*squawk-cli@\([0-9.]*\).*/\1/p' \
    "$rust/../.github/workflows/ci.yml")
if [ -z "$pinned" ] || [ "$ci_pinned" != "$pinned" ]; then
    echo "CI installs squawk $ci_pinned, ci/check.sh pins $pinned" >&2
    status=1
fi
if command -v squawk > /dev/null; then
    installed=$(squawk --version | cut -d ' ' -f 2)
    if [ "$installed" != "$pinned" ]; then
        echo "squawk $installed is installed, ci/check.sh pins $pinned" >&2
        status=1
    fi
    sed -n '/^# PostgreSQL migrations that would/,/^fi$/p' "$check_sh" \
        > "$work/squawk.sh"
    shop="$work/squawk"
    mkdir -p "$shop/crates/store/migrations"
    git -c init.defaultBranch=main init --quiet "$shop"
    # squawk_check: the step as ci/check.sh runs it, with nothing to read.
    squawk_check() {
        (cd "$shop" && sh -eu "$work/squawk.sh") \
            > "$work/squawk.out" 2>&1 < /dev/null
    }
    if ! squawk_check; then
        echo "the migration check ran without .squawk.toml" >&2
        status=1
    fi
    cp "$rust/templates/squawk.toml" "$shop/.squawk.toml"
    if squawk_check || ! grep -q 'no migrations' "$work/squawk.out"; then
        echo "the migration check went on without migrations" >&2
        status=1
    fi
    cat > "$shop/crates/store/migrations/1_orders.sql" <<'SQL'
SET LOCAL lock_timeout = '5s';

CREATE TABLE orders (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    placed_at timestamptz NOT NULL
);
SQL
    git -C "$shop" add .
    cat > "$shop/crates/store/migrations/2_index.sql" <<'SQL'
-- no-transaction
-- squawk-ignore require-lock-timeout
CREATE INDEX CONCURRENTLY orders_placed_at_idx ON orders (placed_at);
SQL
    if ! squawk_check; then
        echo "the migration check rejected safe migrations:" >&2
        cat "$work/squawk.out" >&2
        status=1
    fi
    printf '%s\n' "SET LOCAL lock_timeout = '5s';" \
        'CREATE INDEX orders_placed_at_idx ON orders (placed_at);' \
        > "$shop/crates/store/migrations/2_index.sql"
    if squawk_check \
        || ! grep -q 'require-concurrent-index-creation' "$work/squawk.out"
    then
        echo "the migration check accepted an index that blocks writes" >&2
        status=1
    fi
else
    echo "warning: squawk is not installed, its step is not checked" >&2
fi

if [ "$status" -eq 0 ]; then
    echo "templates: OK"
fi
exit "$status"
