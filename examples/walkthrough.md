# Walkthrough

`sample.log` holds the first 3 KB of the benchmark dataset — mixed JSON and plain-text lines.
Run these from the repo root after `blood build --release`:

```sh
# 1. Pretty view: timestamps + colored levels, JSON messages extracted
./bloodtrail examples/sample.log

# 2. Only problems
./bloodtrail examples/sample.log --min-level warn

# 3. Case-insensitive search
./bloodtrail examples/sample.log -s "POSTGRES"

# 4. Follow a copy and rotate it mid-stream
cp examples/sample.log /tmp/live.log
./bloodtrail -f /tmp/live.log &
mv /tmp/live.log /tmp/live.log.1      # logrotate-style rename
tail -3 examples/sample.log >> /tmp/live.log   # wait: new file needs creating first
touch /tmp/live.log && tail -3 examples/sample.log >> /tmp/live.log
# the follower reopens the new file and prints the appended lines

# 5. Structured output for agents
./bloodtrail examples/sample.log --level error --json-lines | head -1

# 6. CSV export
./bloodtrail examples/sample.log --level error --export csv

# 7. Group repeated errors by normalized signature
./bloodtrail examples/sample.log --group-errors

# 8. Merge two files chronologically
head -50 examples/sample.log > /tmp/a.log
tail -50 examples/sample.log > /tmp/b.log
./bloodtrail /tmp/a.log /tmp/b.log --merge --json | head -3
```
