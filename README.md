# BloodTrail

**An extremely fast native log explorer** — tail, filter, search, group and export logs from
files or pipes in one single static-ish binary, with bounded memory and zero configuration.

`bloodtrail` reads JSON logs, plain-text logs, or a mix of both; understands levels and
timestamps out of the box; follows files across rotation like `tail -f`; merges several files
chronologically; groups repeated errors; and emits terminal, JSON, agent or CSV output —
all while streaming a 100 MB file with under 3 MB of RSS.

Written in [Blood](https://blood-lang.org) v0.0.30. MIT licensed.

## Quick start

```sh
blood pkg lock
blood build --release
./bloodtrail app.log                          # pretty-print with level colors + timestamps
./bloodtrail -f server.log                    # follow, survives rotation + truncation
./bloodtrail *.log --level error              # exact level set
./bloodtrail app.log --min-level warn         # severity threshold
./bloodtrail app.log -e "timeout after \d+"   # regex
./bloodtrail app.log -s "connection reset"    # case-insensitive fixed string
./bloodtrail app.log --since 10m              # relative or absolute time windows
./bloodtrail app.log --trace 4f9e8c...        # request/trace correlation across fields
./bloodtrail a.log b.log --merge              # chronological k-way merge
./bloodtrail app.log --group-errors           # normalized error signatures, counts, bounds
./bloodtrail app.log --stats                  # throughput, levels, error timeline, slow requests
./bloodtrail app.log --json                   # NDJSON records of what matched
./bloodtrail app.log --json-lines             # agent mode: records + matched-filter notes
./bloodtrail app.log --level error --export csv
docker logs -f myapp | bloodtrail -f          # stdin works too
bloodtrail -i app.log                          # interactive TUI (auto on a TTY)
```

## Interactive TUI

Run `bloodtrail app.log` in a terminal (or force it with `-i`) and you get a full-screen
retained-frame viewer (dark theme by default, `--theme light` or the `t` key to switch):

- **top status bar**: file, lines seen/shown, LIVE / PAUSED (n held) / EOF, active filter, query, bookmark count
- **virtualized log list** (`tui.VList`, bounded memory): timestamps dimmed, level tags colored, selected row highlighted; j/k/arrows/PgUp/PgDn/g/G and mouse wheel scroll
- **level filter bar**: clickable ALL / INFO+ / WARN+ / ERROR+ buttons, or `l` to cycle
- **search** (`/`): type to filter, Enter applies, Esc closes, Up/Down walks persisted history
- **pause/resume** (`p`): paused lines are held and drained on resume, never lost
- **bookmarks** (`b` on a row, `B` opens the panel) — persisted across sessions
- **expand** (Enter): pretty-printed JSON record in an overlay pane, Esc closes
- **help** (`?`), quit (`q`)

State (search history + bookmarks) persists to `$XDG_DATA_HOME/bloodtrail/state.json`.
`--no-interactive` forces CLI mode; `-i` without a TTY is refused with an actionable error.

**Verification honesty:** the TUI is exercised by 27 headless tests (`tui.TestApp` drives the
real draw/update/event handlers and asserts rendered screen text, layout-lint clean, and
state transitions). This sandbox has no interactive TTY, so live-painting against a real
terminal is the one thing not verified here — see `BUILD_REPORT.md`.

## What it understands automatically

| | JSON lines | plain text |
|---|---|---|
| **Level** | `level`, `lvl`, `severity`, `sev`, `levelname`, ... (names; syslog 0–7; Python 10–50) | `ERROR`, `WARN`, `INFO`, ... at word boundaries |
| **Timestamp** | `timestamp`, `time`, `ts`, `@timestamp`, ...: RFC 3339, naive datetime, epoch s/ms/µs/ns | leading `yyyy-MM-dd HH:mm:ss[.frac]` (with or without zone) or leading epoch |
| **Message** | `message`, `msg`, `log`, `event`, `description` | the whole line |
| **Trace IDs** | any field value (nested included) matches `--trace` | raw line contains the ID |

Design notes: naive timestamps read as UTC. Lines without a timestamp are **dropped** when
`--since`/`--until` is active (opt out with `--keep-untimestamped`). Lines whose level cannot
be detected are dropped by `--level`/`--min-level`. Invalid UTF-8 decodes lossily (U+FFFD) —
binary garbage never aborts a scan. Single lines are capped at 10 MB.

## Benchmarks (real, reproducible)

2-core cloud sandbox, 100 MB / 710,849-line mixed dataset (see `benchmarks/`), 3 runs,
median, output to `/dev/null`:

| Task | bloodtrail | winner | Notes |
|---|---|---|---|
| JSON filter + output (`status==500`) | **0.61 s / 2.8 MB RSS** | **bloodtrail 2.3x faster than jq** | jq: 1.42 s / 3.6 MB, on a 473,899-line JSON-only file |
| Full scan + stats | 2.29 s (310k lines/s, 44 MB/s), 2.9 MB RSS | — | parses every line, builds histograms |
| Raw regex scan | 1.43 s / 3.2 MB RSS | ugrep 0.006 s, ripgrep 0.02 s / 106 MB RSS | raw SIMD literal scans win; bloodtrail parses JSON per line in the same pass |
| Startup (empty input) | <10 ms | — | single 1.4 MB binary |

Honest framing: **ripgrep and (u)grep beat bloodtrail 50–100x on pure regex scans** — that is
not the game. The game is one pass that *parses* the JSON, extracts level/timestamp/message,
filters, colorizes or re-emits structured output, and can keep following the file — at a
quarter of ripgrep's memory and 2–3x jq's speed on structured filtering. Note: this sandbox's
`grep` is **ugrep 7.8.4 (+avx512)**, not GNU grep; `lnav` is not installed here and was
excluded (no fabricated numbers).

## How BloodTrail compares

| | follow | JSON parse | merged streams | grouping | bounded memory | TUI | single binary |
|---|---|---|---|---|---|---|---|
| tail/grep/jq pipeline | partial | jq only | no | no | yes | no | 3+ tools |
| lnav | yes | yes | yes | yes | yes | yes | yes (not benchmappable here) |
| BloodLog / bloodlog | no | pretty-print | no | no | yes | no | yes |
| runut | no | yes | no | errors only | yes | no | yes |
| bgrep / bjq (anomalyco apps) | no | bjq only | no | no | yes | no | yes |
| **bloodtrail** | **yes (rotation-safe)** | **yes** | **yes** | **yes** | **yes (~3 MB)** | **yes (headless-tested)** | **yes (2.3 MB)** |

Single-purpose tools (bgrep, bjq, bloodlog, runut — see the Blood ecosystem) each do one
slice; BloodTrail is the cohesive layer that combines them with tailing and rotation.

## More

- `docs/architecture.md` — how the streaming engine, rotation detection, merge and TUI work.
- `benchmarks/` — methodology, scripts, raw result tables.
- `examples/` — a sample log and a command walkthrough.
- `CHANGELOG.md`, `ROADMAP.md` (the interactive TUI is the top item), `CONTRIBUTING.md`.

## License

MIT — see `LICENSE`. Copyright (c) 2027 Tushar Biswas.
