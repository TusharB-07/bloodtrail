import random, time, json, sys
random.seed(42)
out = sys.argv[1]; target = int(sys.argv[2]) if len(sys.argv) > 2 else 100*1024*1024
base = 1794000000
services = ["auth", "billing", "search", "ingest", "notify"]
msgs = [
    (10, "INFO",  "request served"), (8, "INFO", "cache hit for user {uid}"),
    (6, "WARN",  "slow query took {n} ms"), (4, "ERROR", "connection refused to postgres at 10.0.{n}.{n}:5432"),
    (3, "ERROR", "timeout after {n} ms calling upstream {svc}"), (2, "DEBUG", "cache miss key=user:{uid}:cart"),
    (2, "INFO",  "request served trace_id={tid} duration_ms={n}"), (1, "FATAL", "panic: runtime error index out of range [{n}]"),
    (1, "ERROR", 'failed to open "/etc/config.yaml": no such file'), (2, "WARN", "disk usage at {n}% on /dev/sda1"),
]
weights = [m[0] for m in msgs]
written = 0
with open(out, "w") as f:
    i = 0
    while written < target:
        w = random.choices(msgs, weights)[0]
        ts = base + i // 50
        tid = "%08x%04x%04x%04x%012x" % (random.getrandbits(32), random.getrandbits(16), random.getrandbits(16), random.getrandbits(16), random.getrandbits(48))
        msg = w[2].format(n=random.randint(1, 99999), uid=random.randint(1, 10**6), svc=random.choice(services), tid=tid)
        if i % 3:
            line = json.dumps({"ts": ts, "level": w[1], "service": random.choice(services), "message": msg, "trace_id": tid, "status": random.choice([200, 200, 200, 404, 500]), "duration_ms": random.randint(1, 3000)})
        else:
            line = time.strftime("%Y-%m-%dT%H:%M:%S", time.gmtime(ts)) + " " + w[1] + " " + msg + " from " + random.choice(services)
        f.write(line + "\n")
        written += len(line) + 1
        i += 1
print(f"wrote {written/1e6:.1f} MB, {i} lines")
