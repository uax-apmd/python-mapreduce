#!/usr/bin/env python3
import sys

current_key = None
current_sum = 0

for line in sys.stdin:
    key, val = line.rstrip("\n").split("\t", 1)
    val = int(val)

    if current_key is None:
        current_key = key

    if key == current_key:
        current_sum += val
    else:
        sys.stdout.write(f"{current_key}\t{current_sum}\n")
        current_key = key
        current_sum = val

if current_key is not None:
    sys.stdout.write(f"{current_key}\t{current_sum}\n")
