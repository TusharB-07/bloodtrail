# Show HN draft

Title: BloodTrail – a native log explorer that tails, parses and groups logs in one binary

I keep a pipeline of `tail -f | grep --line-buffered | jq` running in a terminal tab, and it
breaks the moment the file rotates or a line isn't JSON. So I wrote BloodTrail in Blood
(a new native systems language): one 1.4 MB binary that tails with rotation detection, parses
JSON *and* plain text, filters by level/regex/time window/trace ID, merges files
chronologically, groups repeated errors, and outputs colorized text, NDJSON, agent-ready
records or CSV.

It streams: 100 MB scan at ~3 MB RSS, 310k lines/s including full JSON parsing, and it beats
jq 2.3x on structured filtering (0.61s vs 1.42s on a 68 MB JSON log) — while ripgrep still
destroys it on raw regex scans (0.02s vs 1.4s), which I publish openly in the repo. The
interesting comparison is "parse + filter + re-emit", not "find a string".

Rotation handling is the part I'm proudest of: the tailer tracks inode + size, re-arms on
appends, and reopens on rename+create or copytruncate — verified by tests that swap the file
mid-follow.

HN comments I expect: "where's the TUI" — it's the top roadmap item, the tui package is
already locked as a dependency. Yes, lnav exists and is great; it also wasn't installable in
the sandbox I benchmarked in, so I didn't fabricate numbers for it.
