# Benchmarks

Methodology: a 100 MB dataset of mixed JSON (2/3) and plain-text (1/3) log lines with levels,
timestamps, trace IDs and durations — generated deterministically by `scripts/gen_logs.py`
(seed 42). Each tool runs 3 times via GNU `time -v`, output redirected to `/dev/null`;
tables below are medians. Hardware: 2-core x86-64 cloud sandbox (Alibaba Linux, page-cached
input); rerun locally with `scripts/bench.sh`.

Ground rules: real numbers only, including losses. This sandbox's `grep` is
**ugrep 7.8.4 +avx512** (not GNU grep) and its `jq` is a fast build; `lnav` is **not
installed** here and is excluded rather than guessed.

## Results (2027-01-02)

Full tables: `results/2027-01-02-2core-sandbox.md`.

| Task | Tool | Median wall | Peak RSS |
|---|---|---|---|
| Level filter (`error`), 100 MB | bloodtrail | 1.34 s | 2.8 MB |
| | ugrep 7.8.4 | 0.006 s | 2.4 MB |
| | ripgrep 14 | 0.03 s | 106 MB |
| Regex `timeout after [0-9]+` | bloodtrail | 1.43 s | 3.2 MB |
| | ugrep | 0.006 s | 2.2 MB |
| | ripgrep | 0.02 s | 106 MB |
| JSON filter `status==500` (68 MB JSON-only) | **bloodtrail** | **0.61 s** | **2.8 MB** |
| | jq | 1.42 s | 3.6 MB |
| Passthrough (no filter) | bloodtrail | 1.48 s | 2.9 MB |
| | cat | 0.01 s | 1.9 MB |
| Full scan + `--stats` | bloodtrail | 2.29 s | 2.9 MB |
| `-f -n 10` startup+print | bloodtrail | 0.09 s | 3.2 MB |
| | tail -n 10 | <0.01 s | 2.0 MB |

Reading: raw SIMD scans (ugrep, ripgrep) win pure string matching by 50–100x on cached data —
bloodtrail parses every line (JSON, level, timestamp) in the same pass instead. On the
structured-filtering task that actually requires parsing, bloodtrail beats jq 2.3x with less
memory. bloodtrail's RSS is flat (~3 MB) because nothing loads whole files; ripgrep's 106 MB
is its mmap working set.

Binary sizes: bloodtrail 1,395,968 bytes; ripgrep 5,266,104 bytes; jq 30,800 bytes (wrapper).
