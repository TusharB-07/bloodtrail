# Demo storyboard (90-second terminal recording)

1. **Setup (5s)**: `python3 benchmarks/scripts/gen_logs.py /tmp/demo.log $((20*1024*1024))`
2. **First look (10s)**: `bloodtrail /tmp/demo.log | head` — colors, `HH:MM:SS.mmm LEVEL`
   pretty rows.
3. **Filter (10s)**: `bloodtrail /tmp/demo.log --level error,warn | head` — instant narrowing.
4. **Correlate (10s)**: pick a trace_id from output; `bloodtrail /tmp/demo.log --trace <id>`
   — one request's journey across services.
5. **Window (5s)**: `bloodtrail /tmp/demo.log --since 5m --min-level warn`.
6. **Structure (10s)**: `bloodtrail /tmp/demo.log -s "status\": 500" --json | head -3` —
   clean NDJSON with parsed `fields`.
7. **Grouping (10s)**: `bloodtrail /tmp/demo.log --group-errors` — signatures, counts,
   first/last times.
8. **Stats (10s)**: `bloodtrail /tmp/demo.log --stats` — histogram + per-minute error bars.
9. **Follow + rotation (15s)**: split terminal; `bloodtrail -f /tmp/demo.log` in one pane;
   in the other: `mv /tmp/demo.log /tmp/demo.log.1 && touch /tmp/demo.log` + append a line —
   the follower picks up the new file without a hiccup.
10. **Pipe (5s)**: `docker logs app 2>&1 | bloodtrail -f --min-level warn` — stdin mode.

Close on: `ls -la bloodtrail` — 1.4 MB, one file, no runtime.
