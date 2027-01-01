This is a Blood package (`package.blood` + `.blood` files).

- Language: Blood v0.0.30. Install: `curl -fsSL https://blood-lang.org/install.sh | sh`.
- `blood pkg lock` after cloning; deps: `regex` (pure), `tui` (+`terminal`, caps `[.Env]`, ffi).
- Modules in `src/` (`record`, `filter`, `group`, `render`, `scan`, `tui_app`) with
  `*_tests.blood` siblings; CLI + engine in `main.blood` (namespace `bloodtrail`),
  TUI in `src/tui_app.blood` (namespace `bloodtrail.tuiapp`).
- Cross-module names need full paths: `bloodtrail.record.Level`, not `record.Level`.
- Engine rule: streaming only. Never `Fs.read` a whole log file; use `std.io.FdLineReader`
  behind `bloodtrail.scan.Tail` and keep buffers bounded.
- Linear values (`std.os.Fd`, `FdLineReader`) must be consumed on every exit path — close on
  failure exits; the checker enforces it.
- TUI rules: draw/update/on_event are plain pub fns (`app_draw`, `app_update`,
  `app_on_event`) so `tui.TestApp` can drive them headlessly; never put I/O in them.
  The feeder task is the only place that touches files; it talks to the UI through
  `std.sync.Channel<Msg>` + `terminal.WakeChannel` (fork jobs cannot capture non-Copy
  locals — pass the file list through a channel, as `launch` does).
- Verify with: `blood check && blood lint && blood test && blood build --release`.
- Benchmarks: `python3 benchmarks/scripts/gen_logs.py /tmp/bt-bench.log $((100*1024*1024))`
  then `benchmarks/scripts/bench.sh` (needs GNU time, ripgrep, jq, ugrep/grep, tail).
