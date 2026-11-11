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
#   unsafe_code relaxed to deny and uses the root clippy.toml and
#   cbindgen.toml.
# Needs cargo, jq and cargo-deny. Exits non-zero on the first mismatch report.
set -euo pipefail

repo=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

cp -R "$repo/tests/templates/." "$work/"
cat "$work/Cargo.header.toml" "$repo/templates/cargo-workspace.toml" \
    > "$work/Cargo.toml"
rm "$work/Cargo.header.toml"
cp "$repo/templates/clippy.toml" "$repo/templates/rustfmt.toml" \
    "$repo/templates/deny.toml" "$work/"
cp "$repo/templates/core-clippy.toml" "$work/crates/fixture-core/clippy.toml"
cp "$repo/templates/core-deny.toml" "$work/crates/fixture-core/deny.toml"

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
    if ! grep -qxF -- "$line" "$repo/templates/core-clippy.toml"; then
        echo "missing in core-clippy.toml: $line" >&2
        status=1
    fi
done < <(grep -vE '^[[:space:]]*(#|$)' "$repo/templates/clippy.toml")

echo "== reference/ follows the templates"
lint_sections() {
    awk '/^\[/ { inside = ($0 ~ /^\[workspace\.lints\./) } inside' "$1"
}
diff -u <(lint_sections "$repo/templates/cargo-workspace.toml") \
    <(lint_sections "$repo/reference/Cargo.toml") || status=1
diff -u "$repo/templates/clippy.toml" "$repo/reference/clippy.toml" \
    || status=1
diff -u "$repo/templates/core-clippy.toml" \
    "$repo/reference/domain/clippy.toml" || status=1
diff -u "$repo/templates/core-deny.toml" "$repo/reference/domain/deny.toml" \
    || status=1
diff -u "$repo/templates/rustfmt.toml" "$repo/reference/rustfmt.toml" \
    || status=1
diff -u "$repo/templates/deny.toml" "$repo/reference/deny.toml" || status=1

echo "== reference/ffi copies the lint tables with unsafe_code = deny"
crate_lint_sections() {
    awk '/^\[/ { inside = ($0 ~ /^\[lints\./) } inside' "$1"
}
diff -u \
    <(lint_sections "$repo/templates/cargo-workspace.toml" \
        | sed -e 's/^\[workspace\.lints\./[lints./' \
            -e 's/^unsafe_code = "forbid"$/unsafe_code = "deny"/' \
            -e '/^$/d') \
    <(crate_lint_sections "$repo/reference/ffi/Cargo.toml" | sed '/^$/d') \
    || status=1
diff -u "$repo/templates/clippy.toml" "$repo/reference/ffi/clippy.toml" \
    || status=1
diff -u "$repo/templates/cbindgen.toml" "$repo/reference/ffi/cbindgen.toml" \
    || status=1

if [ "$status" -eq 0 ]; then
    echo "templates: OK"
fi
exit "$status"
