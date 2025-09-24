#!/usr/bin/env python3
import sys, os, argparse, hashlib

parser = argparse.ArgumentParser()
parser.add_argument("--reducers", type=int, required=True)
parser.add_argument("--outdir", required=True)
args = parser.parse_args()

os.makedirs(args.outdir, exist_ok=True)
files = [open(os.path.join(args.outdir, f"part-{i:05d}"), "a", encoding="utf-8")
         for i in range(args.reducers)]

def part_id(key: str, R: int) -> int:
    h = int(hashlib.md5(key.encode("utf-8")).hexdigest(), 16)
    return h % R

for line in sys.stdin:
    line = line.rstrip("\n")
    if not line or "\t" not in line:
        continue
    k, v = line.split("\t", 1)
    files[part_id(k, args.reducers)].write(f"{k}\t{v}\n")

for f in files:
    f.close()
