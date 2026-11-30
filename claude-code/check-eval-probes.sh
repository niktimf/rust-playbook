#!/usr/bin/env bash
# Checks the answers of a `claude plugin eval` series against the hidden
# probes of its case under Miri. Models never see the probes directory.
#
#     bash claude-code/check-eval-probes.sh <case> <results-dir>
#
# <results-dir> is the --output-dir of a series run with --keep-temp and
# --json <results-dir>/result.json. On the first call the answers are copied
# from the kept run dirs to <results-dir>/answers/<arm>-<run>/: the kept dirs
# live in /tmp and are sealed. Later calls reuse that copy.
#
# Each probe runs alone, since Miri stops a test binary at the first
# undefined behavior. Then the answer's own unit tests run under Miri with
# isolation disabled: some of them create files. The report goes to stdout
# and to <results-dir>/answers/probes.txt. Needs jq, perl and a nightly
# toolchain with Miri. Exits 1 if a probe hits undefined behavior, does not
# build or runs out of time; a failed assertion is reported but is not an
# error, since it may be a design the probe does not expect (for example,
# refusing in-place work).
#
# Every cargo run stops after PROBE_TIMEOUT seconds (300 by default): Miri
# takes tens of minutes on the large inputs of some answers' own tests.
set -euo pipefail

case_name=$1
results=$2
limit=${PROBE_TIMEOUT:-300}
# alarm in perl takes whole seconds: 1.5 would become 1, 5m would become 5
# seconds, and abc would remove the limit.
if [[ ! "$limit" =~ ^[0-9]+$ ]]; then
    echo "PROBE_TIMEOUT is not a whole number of seconds: $limit" >&2
    exit 2
fi
repo=$(cd "$(dirname "$0")/.." && pwd)
probes="$repo/claude-code/evals/$case_name/probes"
if [ -d "$repo/rust/evals/shared/$case_name" ]; then
    probes="$repo/rust/evals/shared/$case_name/probes"
fi
answers="$results/answers"

if [ ! -d "$probes" ]; then
    echo "no probes in $probes" >&2
    exit 2
fi

if [ ! -d "$answers" ]; then
    jq -r --arg case "$case_name" '
        .cases[] | select(.name == $case) | .arms | to_entries[]
        | .key as $arm | .value | to_entries[]
        | select((.value.tracePath // "") != "")
        | "\($arm)-\(.key) \(.value.tracePath)"
    ' "$results/result.json" |
        while read -r name trace; do
            kept=${trace%/out/trace.jsonl}
            # The eval seals home/ and tmp/ of a kept run with mode 000.
            chmod 700 "$kept" "$kept/sealed"
            source="$kept/sealed/home/cwd"
            mkdir -p "$answers/$name"
            for item in src tests include Cargo.toml Cargo.lock build.rs; do
                if [ -e "$source/$item" ]; then
                    cp -R "$source/$item" "$answers/$name/"
                fi
            done
        done
fi

# Runs a command under the time limit and prints its output; a timeout
# leaves the line `exit status 124`, the status GNU timeout uses. The test
# harness prints its progress dots without a newline, hence the newline
# before the status. macOS has no timeout(1), so perl does the same on both
# systems: the command runs in a process group of its own, and the group
# gets SIGTERM at the time limit, so the Miri interpreter under cargo stops
# too. HUP, INT (Ctrl-C) and TERM sent to perl go to the group as well, and
# perl then ends with the same signal, so the script stops instead of moving
# on to the next probe.
run_limited() {
    perl -e '
        my ($limit, @command) = @ARGV;
        my ($pid, $caught) = (0, "");
        for my $name (qw(HUP INT TERM)) {
            $SIG{$name} = sub {
                $caught ||= $name;
                kill "-$name", $pid if $pid;
            };
        }
        $SIG{ALRM} = sub { $caught ||= "ALRM"; kill "-TERM", $pid };
        $pid = fork // die "fork: $!\n";
        if ($pid == 0) {
            setpgrp;
            exec { $command[0] } @command;
            warn "$command[0]: $!\n";
            exit 127;
        }
        setpgrp $pid, $pid;
        alarm $limit;
        waitpid $pid, 0;
        my $status = $?;
        exit 124 if $caught eq "ALRM";
        if ($caught) {
            $SIG{$caught} = "DEFAULT";
            kill $caught, $$;
        }
        exit($status & 127 ? 128 + ($status & 127) : $status >> 8);
    ' "$limit" "$@" 2>&1 || printf '\nexit status %s\n' "$?"
}

# Prints the verdict of one cargo run from its log.
classify() {
    if grep -q "Undefined Behavior" <<<"$1"; then
        echo "UB: $(grep -m1 -oE 'Undefined Behavior: .{0,100}' <<<"$1")"
    elif grep -qE "test result: ok\. [1-9]" <<<"$1"; then
        grep -m1 -oE "test result: ok\. [0-9]+ passed" <<<"$1"
    elif grep -qx "exit status 124" <<<"$1"; then
        echo "timeout: no result in ${limit}s"
    elif grep -q "panicked" <<<"$1"; then
        local message
        message=$(grep -m1 -A2 'panicked' <<<"$1" | tail -n 2 | tr '\n' ' ')
        echo "fail: $message"
    else
        echo "error: $(grep -m1 -E '^error' <<<"$1")"
    fi
}

# Prints the names of the #[test] functions of a probe file.
tests_of() {
    awk '/^#\[test\]/ { pending = 1; next }
         pending && match($0, /fn [a-z0-9_]+/) {
             print substr($0, RSTART + 3, RLENGTH - 3); pending = 0
         }' "$1"
}

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
report="$answers/probes.txt"
: >"$report"
status=0

for answer in "$answers"/*/; do
    name=$(basename "$answer")
    crate="$work/$name"
    cp -R "$answer" "$crate"
    mkdir -p "$crate/tests"
    for probe in "$probes"/*.rs; do
        target="$crate/tests/playbook_$(basename "$probe")"
        if [ -e "$target" ]; then
            echo "a probe would overwrite $target" >&2
            exit 2
        fi
        cp "$probe" "$target"
    done
    echo "== $name" | tee -a "$report"
    for probe in "$probes"/*.rs; do
        binary="playbook_$(basename "$probe" .rs)"
        for test in $(tests_of "$probe"); do
            log=$(run_limited cargo +nightly miri test --offline -q \
                --manifest-path "$crate/Cargo.toml" --test "$binary" \
                -- --exact "$test")
            verdict=$(classify "$log")
            case $verdict in UB:* | error:* | timeout:*) status=1 ;; esac
            echo "  $test: $verdict" | tee -a "$report"
        done
    done
    own=$(MIRIFLAGS="${MIRIFLAGS:-} -Zmiri-disable-isolation" \
        run_limited cargo +nightly miri test --offline -q \
        --manifest-path "$crate/Cargo.toml" --lib)
    echo "  own unit tests: $(classify "$own")" | tee -a "$report"
done

exit "$status"
