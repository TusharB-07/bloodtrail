# Roadmap

## Shipped in 0.1.0

- **Interactive TUI**: retained-frame viewer (`pkg/tui`) with `tui.VList` virtualized
  scrollback, status bar, clickable level filter bar, search input with persisted history,
  pause/resume, persisted bookmarks, expandable records (pretty JSON overlay), help overlay,
  dark/light themes, wheel scrolling. 27 headless `tui.TestApp` tests.
- **Persisted search history & bookmarks** under `$XDG_DATA_HOME/bloodtrail/state.json`.

## Next

1. **Live-terminal QA pass** of the TUI (this sandbox has no TTY; headless tests cover
   logic and rendering, not live painting), then iterate on real-world feel.
2. `--since`/`--until` seek-skipping (seek to window start instead of filtering after
   the fact), including in follow mode.
3. TUI: live throughput in the status bar, saved filter presets, jump-to-bookmark.

## Later

- Syslog `Nov  6 22:05:00` timestamps; logfmt (`key=value`) structured parsing.
- Compressed inputs (`.gz`, `.zip`) via `std.compress`.
- Parallel partitioned scan for multi-core filtering (scan is currently single-threaded).
- `--export jsonl|parquet`, template output (`--format`).
- Remote follow: `docker logs -f` and `kubectl logs -f` via `std.sys.Process` plumbing.
