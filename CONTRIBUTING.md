# Contributing to BloodTrail

BloodTrail is written in [Blood](https://blood-lang.org) (v0.0.30). Contributions welcome!

## Setup

```sh
curl -fsSL https://blood-lang.org/install.sh | sh   # installs ~/.blood/bin/blood
export PATH="$HOME/.blood/bin:$PATH"
blood pkg lock        # restores dependencies (regex, tui)
blood check && blood test && blood build --release
```

## Workflow

1. `blood test` runs only what your edit reaches; `blood test src/record.blood` targets one module.
2. Every module lives in `src/` with a sibling `src/<module>_tests.blood`. Keep new logic pure and tested.
3. Before sending a change: `blood check`, `blood lint` (no new warnings), full `blood test`, and a
   real end-to-end run against `benchmarks/scripts/gen_logs.py` output.
4. Performance-sensitive paths must stay streaming: no whole-file reads, bounded buffers only.
   `--stats` must complete a 100 MB scan in bounded memory (< 10 MB RSS).
5. Benchmarks: `benchmarks/scripts/bench.sh` re-runs the published tables. Update
   `benchmarks/results/` when you change hot paths, and keep honest numbers.

## Style

- Idiomatic Blood: `let` (no `let mut`), `pub`/`priv`, `///` docs, no trailing semicolons.
- Errors: `fails { ... }` + `?`; no `.unwrap()`. Linear values (`std.os.Fd`, readers) must be
  consumed on every path — close on failure exits.
- Cross-module references use full paths (`bloodtrail.record.Level`).
