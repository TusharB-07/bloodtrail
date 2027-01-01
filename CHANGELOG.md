# Changelog

## 0.1.0 (2027-01-02)

First public release.

- Streaming log scanner for files and stdin with bounded memory (~3 MB RSS on a 100 MB scan).
- Line model: JSON-object detection (`std.json.Value`), level extraction from
  `level`/`severity` fields (named, syslog 0-7, Python logging 10-50) and plain-text
  patterns, timestamps (RFC 3339, `yyyy-MM-dd HH:mm:ss[.frac]`, epoch s/ms/us/ns),
  message extraction, lossy UTF-8 decoding.
- Filters: `--level` set, `--min-level`, `-e` regex (pkg `regex`), `-s` case-insensitive
  fixed string, `--since/--until` (relative `10m`/`2h`/`7d` or absolute), `--trace ID`
  (matches any JSON field value or raw line).
- Output: colorized terminal (level colors, dimmed timestamps; NO_COLOR/TERM=dumb/piped
  honored), `--json` NDJSON records, `--json-lines` agent records with `matched` block,
  `--export csv` (RFC 4180).
- `--follow` with rotation and truncation detection (inode + size via `Fs.stat`),
  multi-file round-robin polling, `-n N` tail-from startup lines.
- `--merge`: chronological k-way merge across files by timestamp (undated lines sort last).
- `--group-errors`: normalization (digits to `#`, hex to `0x...`, UUIDs, quoted strings)
  with counts and first/last timestamps.
- `--stats`: throughput, level histogram, per-minute error timeline bars, slow-request
  detection from duration fields.
- Interactive TUI (`pkg/tui`, retained frames): virtualized scrollback (`tui.VList`),
  status bar, clickable level filter bar, search input with persisted history,
  pause/resume, bookmarks (persisted), expandable records with pretty-printed JSON,
  help overlay, dark/light themes, mouse wheel scrolling. Auto-starts on a TTY with
  file arguments; `-i` forces it, `--no-interactive` disables it. State persists to
  `$XDG_DATA_HOME/bloodtrail/state.json`. 27 headless `tui.TestApp` tests drive the
  real handlers and assert rendered output.
- 93 tests; CLI E2E-verified on a 100 MB mixed dataset.

Known gaps (see ROADMAP): live-terminal visual QA of the TUI; `--since` seek-skipping.
