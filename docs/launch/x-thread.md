# X thread draft (5 posts)

1/ Shipped: BloodTrail, a native log explorer in @bloodlang. One 1.4 MB binary replaces my
tail | grep | jq terminal tab. 100 MB scan = ~3 MB RAM, because it never loads the file.

2/ It speaks both dialects: JSON logs (level/severity/timestamp/trace fields, nested too)
and plain text (ERROR/WARN/INFO word-boundary detection, RFC3339 or naive timestamps, epochs
in s/ms/µs/ns). Mixed files just work.

3/ The tailer is rotation-proof: inode + size tracking, re-arm on append, reopen on
rename+create or copytruncate — with tests that swap the file mid-follow. Multi-file follow
and chronological --merge included.

4/ Honest benchmarks (all in-repo, reproducible): structured filtering beats jq 2.3x
(0.61s vs 1.42s, 68 MB JSON). Raw regex? ripgrep wins 50x — published openly. Different game:
bloodtrail parses every line in the same pass at 310k lines/s.

5/ Also: --group-errors normalizes digits/hex/UUIDs/quotes into error signatures with counts,
--stats draws an ASCII error timeline, --json-lines emits agent-ready records. MIT, link in
bio. Next up: the interactive TUI.
