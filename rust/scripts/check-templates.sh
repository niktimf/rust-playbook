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
# - reference/ uses the same lint tables, clippy.toml, rustfmt.toml and
#   deny.toml; reference/domain, the functional core, uses core-clippy.toml
#   and core-deny.toml;
# - reference/ffi, the crate with unsafe code, copies the lint tables with
#   unsafe_code relaxed to deny and uses cbindgen.toml.
# - ci/file-size.sh passes on reference/, rejects a file over the line limit
#   and one over the API limit, also when that file is a mod.rs, accepts a
#   mod.rs that only declares and re-exports, and accepts the files again
#   with the `// file-size:` and `// file-api:` markers;
# - ci/item-order.sh passes on reference/, rejects a type declared below its
#   first use and an impl apart from its type, and accepts the file again
#   with the `// item-order:` marker.
# Needs cargo, jq and cargo-deny. Exits non-zero on the first mismatch report.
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

echo "== ci/file-size.sh"
size_check="$rust/templates/ci/file-size.sh"
bash "$size_check" 250 5 "$rust/reference" || status=1
mkdir -p "$work/size/src"
awk 'BEGIN { for (i = 0; i < 251; i++) printf "const C%d: u8 = 0;\n", i }' \
    > "$work/size/src/long.rs"
if bash "$size_check" 250 99 "$work/size" 2> /dev/null; then
    echo "file-size.sh accepted a file of 251 code lines" >&2
    status=1
fi
echo "// file-size: generated table" >> "$work/size/src/long.rs"
awk 'BEGIN { for (i = 0; i < 6; i++) printf "pub(crate) fn f%d() {}\n", i }' \
    > "$work/size/src/wide.rs"
if bash "$size_check" 250 5 "$work/size" 2> /dev/null; then
    echo "file-size.sh accepted a file with 6 visible items" >&2
    status=1
fi
echo "// file-api: one function per operation" >> "$work/size/src/wide.rs"
bash "$size_check" 250 5 "$work/size" || status=1
mkdir -p "$work/module/src/grown"
{
    awk 'BEGIN { for (i = 0; i < 6; i++) printf "pub mod part%d;\n", i }'
    awk 'BEGIN {
        for (i = 0; i < 6; i++) printf "pub use part%d::P%d;\n", i, i
    }'
} > "$work/module/src/grown/mod.rs"
bash "$size_check" 250 5 "$work/module" || status=1
awk 'BEGIN { for (i = 0; i < 6; i++) printf "pub(crate) fn g%d() {}\n", i }' \
    >> "$work/module/src/grown/mod.rs"
if bash "$size_check" 250 5 "$work/module" 2> /dev/null; then
    echo "file-size.sh accepted a mod.rs with 6 visible items" >&2
    status=1
fi

echo "== ci/item-order.sh"
order_check="$rust/templates/ci/item-order.sh"
bash "$order_check" "$rust/reference" || status=1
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
cat > "$work/order/src/apart.rs" <<'RUST'
pub struct Invoice;

pub struct Line;

impl Invoice {}
RUST
order_report=$(bash "$order_check" "$work/order" 2>&1 || true)
for file in late apart; do
    if grep -q "$file.rs" <<< "$order_report"; then
        echo "// item-order: kept as written" >> "$work/order/src/$file.rs"
    else
        echo "item-order.sh accepted $file.rs" >&2
        status=1
    fi
done
bash "$order_check" "$work/order" || status=1

if [ "$status" -eq 0 ]; then
    echo "templates: OK"
fi
exit "$status"
