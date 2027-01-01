# Architecture

One native binary, five pure engine modules, one CLI driver. Everything streams.

```
              main.blood  (namespace bloodtrail)
   cli.parse<Cli> -> run(cli, now_ns, color_on) -> main() adds Host/Libc layers
        |
        v
  src/scan.blood      Tail: FdLineReader + position/inode/size tracking
        |             Event: Line | Rotated | Truncated | Idle | Eof
        |             Merge: k-way chronological merge (stack of Tails + peeked heads)
        v
  src/record.blood    parse_line -> Parsed { Record, fields: Option<json.Value> }
        |             level: field names, syslog 0-7, Python 10-50, text patterns
        |             ts: RFC 3339 / naive datetime / epoch s-ms-us-ns
        v
  src/filter.blood    Filters (levels, min-level, regex, needle, window, trace) -> matches()
        |
        +-- pretty path --> src/render.blood  colorized line | --json | --json-lines | csv
        +-- --group-errors --> src/group.blood  normalize() + Grouper
        +-- --stats --> Stats (histogram, per-minute error buckets, slow requests)
```

## Bounded memory

No code path reads a whole file. `Tail` keeps an `FdLineReader` (64 KB internal buffer,
10 MB line cap) plus three words of file state. The follow loop holds one reader per file
in a stack, polls `Fs.stat` every 200 ms, and re-arms the reader when the size grows past
its offset. Rotation (inode change) and truncation (size below offset) reopen from byte 0 —
this also covers `logrotate` rename+create and `copytruncate`, and atomic-replace writers
like `std.sys.write_text`. `--stats` aggregates into fixed-size counters and per-minute
buckets; `--group-errors` into a `Map` keyed by the normalized message (bounded by distinct
messages, capped display at `--top`). Measured RSS on a 100 MB scan: ~2.8 MB.

## Merge

`Merge` holds a stack of `Tail`s plus a parallel stack of peeked `Parsed` heads. Each
`next()` drains the stack (pop every pair), refills empty heads by stepping their tail,
reassembles, then emits the head with the smallest `ts_ns` (undated records sort last,
stable in stream order). Blood's linear-ownership rules mean elements move only via
`pop`/`push`/`drain_with` — the stack discipline is what makes the checker accept it.

## Error handling

All I/O flows through `fails { std.sys.IoError, std.io.TooLong }`. Linear readers are closed
on failure paths before `fail` (the compiler rejects a leak otherwise). Invalid UTF-8 never
aborts a scan: lines decode lossily via `std.bytes.validate_utf8` + U+FFFD replacement.

## Interactive TUI

`src/tui_app.blood` is a retained-frame `pkg/tui` app whose three entry points are plain
functions, so tests drive them without a terminal:

- `app_draw(mut State, mut View<Msg>)` — the whole screen from state (repeatable across
  render passes): status bar, search row, level button bar, hints, then a `v.scroll`
  viewport mounting `tui.VList` rows (`offset_y = vr.offset_y - vr.first_y`, the guide's
  virtualization formula), plus modal overlays (detail/bookmarks/help) as siblings.
- `app_update(mut State, Msg) -> tui.Action` — feeder messages: `Lines` batches (held in
  `pending` while paused), `Done`, and `SetLevel` from the level buttons.
- `app_on_event(mut State, terminal.Event) -> tui.Action` — every key/wheel/resize event
  the engine does not turn into a message: search editing (`TextInputState.handle_key`,
  Enter applies, Up/Down history), `l` level cycle, `p` pause, `b`/`B` bookmarks,
  Enter expand, `?` help, `t` theme, `g`/`G`/arrows/PgUp/PgDn/wheel scrolling. The engine
  routes Enter-on-a-focused-Input to `on_event` (settle.blood), which is what makes the
  search box and the expand key coexist.

Bounded memory: the scrollback is capped (`MAX_ROWS`, front half dropped on overflow,
visible view rebuilt); the VList holds one row height per visible record; rendering only
walks `visible_range(viewport, overscan)`.

Feeding: `launch` runs a `fork` task (`feed_finite` or rotation-safe `feed_follow`,
reusing `bloodtrail.scan.Tail`) that batches lines into `std.sync.Channel<Msg>` and wakes
the UI thread through `terminal.WakeChannel` — the cross-thread pattern from the tui
README (fork jobs cannot capture non-Copy locals, so the file list travels through a
bootstrap channel). History and bookmarks persist to
`$XDG_DATA_HOME/bloodtrail/state.json` on exit.

What is verified headlessly (`tui.TestApp`, 27 tests): draw output (status, rows with
level colors and timestamps, filter bar, hints; `tui.lint_layout` reports zero defects),
level filtering by message and `l` cycle, search typing/apply/history cycling,
pause hold+drain, bookmark toggle/panel/removal, expand with pretty JSON, help, theme
toggle, cursor movement and tail-follow, resize, wheel scrolling, button-click message
routing, scrollback cap, persistence round-trip, and quit. Not verifiable in this sandbox:
painting against a live terminal.
