#!/usr/bin/env bash
# Run after importing the project. Override GODOT to select another executable.
set -eu
cd "$(dirname "$0")/.."
log=$(mktemp)
trap 'rm -f "$log"' EXIT
failed=0
total=0
for suite in tests/*.gd; do
    flags=(--headless --fixed-fps 60)
    # The audio thread uses wall time when releasing both sides of a crossfade.
    if [[ $suite == tests/soundtrack.gd ]]; then flags=(--headless); fi
    total=$((total+1))
    if timeout 90 "${GODOT:-godot}" "${flags[@]}" -s "$suite" >"$log" 2>&1 && ! grep -Eq 'SCRIPT ERROR:|^ERROR:' "$log"; then
        echo "PASS $suite"
    else
        echo "FAIL $suite"
        cat "$log"
        failed=$((failed+1))
    fi
done
echo "$((total-failed))/$total passed"
exit "$failed"
