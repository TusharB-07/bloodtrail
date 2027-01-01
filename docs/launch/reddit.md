# r/programming / r/commandline post draft

**BloodTrail: one binary for tailing, parsing, filtering and grouping logs — written in Blood**

After the Nth time my `docker logs -f | grep | jq` pipeline died on rotation, I built the
thing properly. BloodTrail (MIT, Blood v0.0.30):

- `bloodtrail -f app.log` — follows across logrotate rename/copytruncate (inode+size tracking)
- `bloodtrail *.log --level error --since 10m` — knows levels/timestamps from JSON *and* plain text
- `bloodtrail a.log b.log --merge` — chronological merge by timestamp
- `bloodtrail app.log --group-errors` — "connection refused to postgres at 10.0.#.#:# x48538"
- `--stats` — throughput, level histogram, per-minute error bars, slow-request detection
- `--json-lines` — machine records with a `matched` block, made for AI agents
- Streams everything: ~3 MB RSS on a 100 MB file. Single 1.4 MB binary.

Benchmarks in the repo are honest: jq loses 2.3x on JSON filtering; ripgrep wins raw regex
50x (it doesn't parse anything); ugrep-with-AVX512 is absurd. The value is the combined
workflow in one pass.

Roadmap: interactive TUI (deps locked), persisted search history. Feedback very welcome —
especially what you want in the TUI.
