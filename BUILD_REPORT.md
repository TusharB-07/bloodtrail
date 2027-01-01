# BUILD_REPORT — BloodTrail 0.1.0

Date: 2027-01-02 (updated same day with the interactive TUI). Language: Blood v0.0.30
(`blood --version` 0.0.30 #b47e811c).

## Verification summary (exact lines)

```
$ blood check
ok: check
$ blood lint
ok: 0 lint findings
$ blood test
ok listed=0 picked=93 executed=34 passed=93 failed=0 skipped=0 refused=0 cached=59
$ blood build --release
ok: built bloodtrail.main -> bloodtrail
binary bytes: 2314224        (~2.3 MB, includes the TUI)
```

**93 tests, 0 failed, 0 refused**: 66 engine/CLI tests across
`src/{record,filter,group,render,scan}*_tests.blood` plus 27 TUI tests in
`src/tui_tests.blood`. (`executed=34 cached=59`: the result cache skips tests whose inputs
are byte-identical to the last run; per-module runs execute every test fresh.)

## E2E verification performed (all real, 2027-01-02)

Dataset: `benchmarks/scripts/gen_logs.py` → **104.9 MB, 710,849 lines**, 2/3 JSON + 1/3 plain,
levels/timestamps/trace IDs/durations.

```
$ ./bloodtrail /tmp/bt-bench.log | head -3
21:20:00.000 ERROR 2026-11-06T21:20:00 ERROR connection refused to postgres at 10.0.96531.96531:5432 from auth
21:20:00.000 WARN  slow query took 78908 ms
21:20:00.000 INFO  request served

$ ./bloodtrail /tmp/bt-bench.log --level error --json | wc -l
146102

$ ./bloodtrail /tmp/bt-bench.log -e "timeout after [0-9]+" | head -2
21:20:00.000 ERROR timeout after 426 ms calling upstream search
21:20:00.000 ERROR timeout after 56499 ms calling upstream ingest

$ ./bloodtrail /tmp/bt-bench.log --trace 0822e8f307a017fc37f8815e3b8faa18 --json | head -1 | cut -c1-100
{"level":"warn","ts_ns":1794000000000000000,"ts":"2026-11-06T21:20:00Z","source":"/tmp/bt-bench.log",...

$ ./bloodtrail /tmp/bt-bench.log --group-errors | head -6
count     first         last          message
48538	21:20:00.000	01:16:56.000	connection refused to postgres at 10.0.35383.35383:5432
12264	21:20:00.000	01:16:56.000	panic: runtime error index out of range [79819]
12172	21:20:00.000	01:16:56.000	failed to open "/etc/config.yaml": no such file
7399	21:20:00.000	01:16:56.000	timeout after 56499 ms calling upstream ingest
7298	21:20:00.000	01:16:56.000	timeout after 426 ms calling upstream search

$ ./bloodtrail /tmp/bt-bench.log --stats | head -14
lines          710849
throughput     303710.294453994 lines/s
bandwidth      44.49672512875249 MB/s
levels
  debug |#### 36666
  info |######################################## 364017
  warn |################ 145680
  error |################ 146102
  fatal |## 18384
errors per minute
  2026-11-06T21:20:00 |################################### 676
  ...

$ ./bloodtrail /tmp/bt-a.log /tmp/bt-b.log --merge --json | python3 -c "...sorted check"
merged records: 4000 sorted: True

$ cat /tmp/bt-a.log | ./bloodtrail --level warn | wc -l      # stdin pipe
396

$ ./bloodtrail -f /tmp/bt-follow.log --json      # follow + rotation (file replaced mid-follow)
{"level":"info","ts_ns":1794002700000000000,...}   (pre-existing line)
{"level":"warn","ts_ns":1794002701000000000,...}   (appended after 1.2s)
{"level":"error","ts_ns":1794002702000000000,...}  (appended after 1.6s)

$ ./bloodtrail /tmp/bt-bench.log | head -1 | grep -c $'\x1b'   # piped => no color
0

$ ./bloodtrail --help      # full flag help (shown in README)
```

Also verified: `--export csv` (RFC 4180 quoting), `--json-lines` agent records with the
`"matched"` block, `--since 10m` correctly returning 0 for a dataset dated 2026 against a
2027 clock, `--min-level`, `-s` case-insensitivity, rotation via atomic-replace (`stat`
inode change → `Rotated` event), in-place truncation (`OpenHow.Truncate` → `Truncated`
event), CRLF and missing-final-newline handling, invalid UTF-8 → U+FFFD, missing file →
`cannot open` + exit 1, `--stats`/`--group-errors` + `-f` rejected with an actionable error.

## Benchmarks (raw tables in benchmarks/results/2027-01-02-2core-sandbox.md)

2-core x86-64 cloud sandbox; 3 runs; medians; output to /dev/null. **This sandbox's `grep`
is ugrep 7.8.4 +avx512 (not GNU grep) and `lnav` is NOT installed** — lnav is excluded, no
numbers fabricated for it.

| Task | bloodtrail | ugrep | ripgrep | jq | cat |
|---|---|---|---|---|---|
| Level filter, 100 MB | 1.34 s / 2.8 MB RSS | 0.006 s / 2.4 MB | 0.03 s / 106 MB | — | — |
| Regex scan, 100 MB | 1.43 s / 3.2 MB | 0.006 s / 2.2 MB | 0.02 s / 106 MB | — | — |
| JSON filter, 68 MB JSON-only | **0.61 s / 2.8 MB** | — | — | 1.42 s / 3.6 MB | — |
| Passthrough | 1.48 s / 2.9 MB | — | — | — | 0.01 s / 1.9 MB |
| Scan + stats | 2.29 s (310k lines/s) | — | — | — | — |
| `-f -n 10` startup+print | 0.09 s | — | — | — | (tail: <0.01 s) |

Highlights: **2.3x faster than jq on structured filtering** with less memory; **honest loss**
to ugrep/ripgrep on raw string scans (SIMD literal scans vs per-line JSON parsing); flat
~3 MB RSS everywhere (ripgrep's mmap: 106 MB). Binary: 1,395,968 bytes.

## Interactive TUI (added in this pass)

`src/tui_app.blood` (namespace `bloodtrail.tuiapp`) + routing in `main.blood`:
auto-starts when stdin and stdout are TTYs and files are given; `-i` forces it,
`--no-interactive` disables it, `--theme dark|light` selects the theme. Layout: status
bar, search row, clickable level bar (ALL/INFO+/WARN+/ERROR+), hints, virtualized log
list; overlays for record detail (pretty JSON), bookmarks, and help. Keys: `/` search,
`l` level, `p` pause, `b`/`B` bookmarks, Enter expand, `?` help, `t` theme, `g`/`G`,
arrows/PgUp/PgDn, wheel, `q` quit. Feeder task streams via `std.sync.Channel` +
`terminal.WakeChannel` (file list reaches the worker through a bootstrap channel, since
fork jobs cannot capture non-Copy locals). History + bookmarks persist to
`$XDG_DATA_HOME/bloodtrail/state.json`.

**Headless-verified behaviors (27 tests through `tui.TestApp`, driving the real
`app_draw`/`app_update`/`app_on_event`):** rendered output (status counts, LIVE/PAUSED/EOF,
level tags, timestamps, filter buttons, hints — and `tui.lint_layout` reports zero layout
defects); level filtering via button message and via `l` cycling; search typing, Enter
apply, Esc close, Up/Down history cycling, duplicate suppression; pause holds lines and
resume drains them without loss; bookmark toggle, panel, removal; Enter opens the record
overlay with pretty-printed JSON, Esc closes it (verified against rendered text before and
after); help overlay; theme toggle redraws; cursor movement leaves tail-follow, `G`
resumes it; resize updates the viewport; wheel scrolls (both directions, follow resumption
at bottom); a real click on the level bar emits `SetLevel` through the view's message
table; the scrollback cap drops the front half at 100k rows; persisted state round-trips
through `Env.Test` + `MemFs`; empty viewer renders its waiting state; `q` quits.

**Not verified here (no interactive TTY in this sandbox):** live painting against a real
terminal (colors on glass, alt-screen transitions, live typing latency), and the
`fork`+`WakeChannel` feed loop against a live pty. The feed pattern follows the tui
package's own pipe-backed runtime test (`run_with_host` over `Host.from_fds` with a
stopper task), and every component it uses is covered by unit tests, but the composed
live loop is the honest remaining gap. CLI routing IS verified end-to-end: `-i` without a
TTY exits 2 with an actionable message; `--no-interactive` and all piped invocations
behave exactly as before (regression transcript re-run below).

## Deviations and limitations (honest)

1. **TUI live-terminal QA is pending** (see above): logic and rendering are
   headless-tested; nothing in this sandbox exercised a real terminal session.
2. `--since`/`--until` filter after parse; they do not seek. A `--since` scan still reads
   the whole file (streaming, bounded memory).
4. `--merge` with `-f` merges the finite backlog chronologically; live follow after that is
   round-robin per poll cycle (documented in `docs/architecture.md`). In the TUI, feeds are
   per-file round-robin (not merged) while following.
5. Lines without timestamps are dropped under `--since`/`--until` (opt out:
   `--keep-untimestamped`); unknown-level lines are dropped by level filters. Both documented.
6. `--stats` slow-request detection reads `duration`/`dur`/`elapsed`/`latency` and any key
   containing `ms`/`millis` (or `sec` → ×1000); documented assumption.
7. Naive timestamps (no zone) are read as UTC.
8. lint: zero warnings; two advice-level notes remain (`Sink` unmarked-copy advice;
   `reopen_fresh` unused-fails advice — the `fails` clause is required by the checker for
   its `?` calls, so the advice is a false positive and kept).
9. `--help` shows the program name as `cli` (derive default) — cosmetic only.
10. TUI search is a case-insensitive substring on the raw line (regex search is CLI-only
    for now); the TUI level filter is a threshold (ALL/INFO+/WARN+/ERROR+), not an exact
    set like the CLI's `--level`.

## What was built (file map)

- `main.blood` — `@derive(cli.Command)` CLI, engine driver, stats/group reports, TTY/color
  detection (`fstat` char-device + `NO_COLOR`/`TERM`), exit codes.
- `src/record.blood` — line model: JSON detection (`std.json.Value`), level (names, syslog
  0–7, Python 10–50, text patterns at word boundaries), timestamps (RFC 3339, naive
  datetime, epoch s/ms/µs/ns with sanity bounds), message, lossy UTF-8.
- `src/filter.blood` — filters + `--since/--until` relative-time parsing, level sets,
  case-insensitive search, regex compile (`(?i)` wrapping), `--trace`.
- `src/render.blood` — colorized output, NDJSON, agent records, CSV (RFC 4180), level
  colors/tags, `HH:MM:SS.mmm` formatting.
- `src/group.blood` — normalization (digits→`#`, `0x` hex→`0x...`, UUIDs→`uuid`, quoted
  strings→`"..."`, whitespace collapse) + grouping with first/last timestamps.
- `src/tui_app.blood` — interactive TUI: State/Msg, `app_draw`/`app_update`/`app_on_event`,
  VList virtualization, pause/bookmarks/search-history, modal overlays, feeder task
  (`feed_finite`/`feed_follow` over `bloodtrail.scan.Tail`), `launch` wiring
  (`fork` + `std.sync.Channel` + `terminal.WakeChannel`), persisted state.
- `src/scan.blood` — `Tail` (FdLineReader + inode/size rotation/truncation detection,
  append re-arm), `Merge` (chronological k-way merge over a stack of tails),
  `close_tails`/`Merge.close` for linear cleanup.
- `benchmarks/` — generator, `bench.sh`, raw results; `docs/`, `examples/`, launch docs,
  CI workflow, LICENSE (MIT, Tushar Biswas), CONTRIBUTING, CHANGELOG, ROADMAP, AGENTS.

## Next steps

ROADMAP.md — live-terminal QA of the TUI, then `--since` seek-skipping, then TUI
filter presets and live throughput.
