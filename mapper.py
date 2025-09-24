#!/usr/bin/env python3
import sys, json
for line in sys.stdin:
    line=line.strip()
    if not line:
        continue
    try:
        rec = json.loads(line)
        t = rec.get("user","unknown")
        sys.stdout.write("{}\t1\n".format(t))
    except Exception:
        continue
