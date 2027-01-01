#!/usr/bin/env bash
# Reproduces benchmarks/results tables. Requires: GNU time, ripgrep, jq, ugrep/grep, tail.
set -euo pipefail
cd "$(dirname "$0")/../.."
BIN=./bloodtrail
DATA=${1:-/tmp/bt-bench.log}
JSON=${2:-/tmp/bt-json-only.log}
TIMEV=$(command -v time); [ -x "$TIMEV" ] || TIMEV=/usr/bin/time
[ -x "$BIN" ] || { echo "build first: blood build --release" >&2; exit 1; }
[ -f "$DATA" ] || python3 benchmarks/scripts/gen_logs.py "$DATA" $((100*1024*1024))
if [ ! -f "$JSON" ]; then grep '^{' "$DATA" > "$JSON"; fi
row() { local label="$1"; shift; local walls=() rss=()
  for _ in 1 2 3; do "$TIMEV" -v "$@" >/dev/null 2>/tmp/bt-tv.err
    walls+=("$(grep 'Elapsed (wall' /tmp/bt-tv.err | awk '{print $NF}')")
    rss+=("$(grep 'Maximum resident' /tmp/bt-tv.err | awk '{print $NF}')"); done
  printf '| %s | %s %s %s | %s KB |\n' "$label" "${walls[0]}" "${walls[1]}" "${walls[2]}" \
    "$(printf '%s\n' "${rss[@]}" | sort -n | sed -n 2p)"; }
echo "| task | tool | wall x3 | median RSS |"; echo "|---|---|---|---|"
echo "### level filter (error) on $(du -h "$DATA" | cut -f1)"
row bloodtrail "$BIN" "$DATA" --level error
row grep "$(command -v grep)" -i '"level": *"error"' "$DATA"
row ripgrep "$(command -v rg)" '"level": *"error"' "$DATA"
echo "### regex timeout-after"
row bloodtrail "$BIN" "$DATA" -e "timeout after [0-9]+"
row grep "$(command -v grep)" -E "timeout after [0-9]+" "$DATA"
row ripgrep "$(command -v rg)" "timeout after [0-9]+" "$DATA"
echo "### JSON filter status==500 on JSON-only $(du -h "$JSON" | cut -f1)"
row bloodtrail "$BIN" "$JSON" -s '"status": 500'
row jq "$(command -v jq)" -c 'select(.status==500)' "$JSON"
echo "### passthrough + stats"
row bloodtrail "$BIN" "$DATA"
row cat cat "$DATA"
row "bloodtrail --stats" "$BIN" "$DATA" --stats
