#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."
engine=${GODOT:-godot}
version=$("$engine" --version)
if [[ $version != 4.6.3.stable.* || $version == *mono* ]]; then
    printf 'Expected Godot 4.6.3 Standard, got %s\n' "$version" >&2
    exit 1
fi
printf 'KEELBREAK | Godot %s\n' "$version"
# Catch startup/parser errors even when --quit-after makes Godot exit with code 0.
run_case() {
    local expected=$1 output status=0
    shift
    output=$("$engine" --headless "$@" 2>&1) || status=$?
    if ((status != 0)) || grep -Eq 'ERROR:|WARNING:|^FAIL ' <<<"$output" || ! grep -Fq "$expected" <<<"$output"; then
        printf '%s\n' "$output" >&2
        exit 1
    fi
    grep -E '^(T[0-9]|RATE|M0|BENCH|LESSON|EXTRA|INPUT)' <<<"$output" || true
}
run_case 'Godot Engine' --import
run_case '0 failed' --fixed-fps 60 --quit-after 1300 tests/boot.tscn
baseline=""
for fps in 30 60 120 144 165 240 360 500; do
    printf 'Render cadence %s fps\n' "$fps"
    run_case 'T01 |' --fixed-fps "$fps" --quit-after "$((fps * 7))" tests/stride.tscn
    result=$(run_case '0 failed' --fixed-fps "$fps" --quit-after "$((fps * 12))" tests/rate.tscn) || {
        printf '%s\n' "$result" >&2
        exit 1
    }
    printf '%s\n' "$result"
    timeline=$(grep '^RATE |' <<<"$result")
    if [[ -n $baseline && $baseline != "$timeline" ]]; then
        printf 'FAIL | physics diverged at %s fps\n' "$fps" >&2
        exit 1
    fi
    baseline=$timeline
done
run_case '0 failed' --fixed-fps 60 --quit-after 10 tests/bench.tscn
run_case '0 failed' --fixed-fps 60 --quit-after 13000 tests/lesson.tscn
printf '%s\n' "PASS | KEELBREAK M0–M1"
