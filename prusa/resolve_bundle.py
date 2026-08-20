#!/usr/bin/env python3
"""Flatten a PrusaSlicer vendor bundle's inherits-chain into a standalone config."""
import re, sys, configparser

def load(path):
    secs, cur = {}, None
    for raw in open(path):
        line = raw.rstrip("\n")
        m = re.match(r"^\[([^\]]+)\]\s*$", line)
        if m:
            cur = m.group(1); secs[cur] = []
            continue
        if cur is not None:
            secs[cur].append(line)
    out = {}
    for name, lines in secs.items():
        d, key = {}, None
        for l in lines:
            m = re.match(r"^([a-zA-Z0-9_]+)\s*=\s*(.*)$", l)
            if m:
                key = m.group(1); d[key] = m.group(2)
            elif key and (l.startswith(" ") or l.startswith("\t") or l == ""):
                d[key] += "\n" + l
        out[name] = d
    return out

def resolve(secs, name, kind, seen=None):
    seen = seen or set()
    if name in seen: return {}
    seen.add(name)
    key = f"{kind}:{name}"
    if key not in secs: sys.exit(f"missing section [{key}]")
    d = secs[key]
    merged = {}
    for parent in [p.strip() for p in d.get("inherits", "").split(";") if p.strip()]:
        merged.update(resolve(secs, parent, kind, seen))
    merged.update({k: v for k, v in d.items() if k not in ("inherits", "renamed_from")})
    return merged

bundle, printer, prnt, fil = sys.argv[1:5]
secs = load(bundle)
cfg = {}
cfg.update(resolve(secs, prnt, "print"))
cfg.update(resolve(secs, fil, "filament"))
cfg.update(resolve(secs, printer, "printer"))
for k in sorted(cfg):
    print(f"{k} = {cfg[k]}")
