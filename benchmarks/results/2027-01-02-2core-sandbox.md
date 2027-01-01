# Raw results — 2027-01-02, 2-core x86-64 cloud sandbox

Dataset: 104.9 MB, 710,849 lines (2/3 JSON, 1/3 plain), seed 42. JSON-only variant: 473,899 lines.
Runs: 3 per tool via GNU time -v, output > /dev/null. lnav not installed (excluded).

## level filter --level error (100 MB)
```
bloodtrail  runs: 0:01.34 0:01.33 0:01.41 | median RSS 2808 KB
ugrep 7.8.4+avx512  runs: 0:00.00 0:00.00 0:00.00 | median RSS 2396 KB
ripgrep  runs: 0:00.03 0:00.03 0:00.02 | median RSS 106384 KB
```
## regex 'timeout after [0-9]+' (100 MB)
```
bloodtrail  runs: 0:01.45 0:01.40 0:01.46 | median RSS 3200 KB
ugrep  runs: 0:00.00 0:00.00 0:00.00 | median RSS 2240 KB
ripgrep  runs: 0:00.02 0:00.02 0:00.02 | median RSS 106412 KB
```
## JSON filter status==500 (68 MB JSON-only, 473,899 lines)
```
bloodtrail -s  runs: 0:00.61 | RSS 2832 KB  <-- 2.3x faster
jq -c select   runs: 0:01.42 | RSS 3576 KB
```
## passthrough / stats (100 MB)
```
bloodtrail (no filter)  runs: 0:01.48 0:02.02 0:02.73 | median RSS 2880 KB
cat  runs: 0:00.01 x3 | median RSS 1948 KB
bloodtrail --stats  run: 0:02.29 | RSS 2892 KB | 710,849 lines -> 310k lines/s, 44 MB/s
```
## startup + tail
```
bloodtrail < /dev/null  0:00.00 x3 (sub-10ms)
bloodtrail -f -n 10 (startup+print+poll)  runs: 0:00.09 0:00.09 0:00.08 | RSS 3200 KB
tail -n 10  0:00.00 x3 | RSS 1992 KB
```
## sizes
```
bloodtrail 1,395,968 bytes | ripgrep 5,266,104 | jq 30,800 (wrapper)
```
