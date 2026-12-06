#!/usr/bin/env python3
"""Build assets/autoeq/autoeq.json from an AutoEq checkout.

Usage: python3 -I tool/autoeq/build_autoeq_asset.py <path to AutoEq checkout>
Layout read: results/<source>/[<rig> ]<over-ear|in-ear|earbud>/<Model>/<Model> ParametricEQ.txt
"""
import json, os, re, subprocess, sys
from collections import Counter

KINDS = {"over-ear": "Over-ear", "in-ear": "In-ear", "earbud": "Earbud"}
PREAMP = re.compile(r"^Preamp:\s*(-?[\d.]+)\s*dB\s*$")
FILTER = re.compile(
    r"^Filter\s+\d+:\s+(ON|OFF)\s+(\w+)\s+Fc\s+(-?[\d.]+)\s+Hz\s+Gain\s+(-?[\d.]+)\s+dB\s+Q\s+(-?[\d.]+)\s*$")
OK_TYPES = {"LSC", "PK", "HSC"}


def num(s):
    v = float(s)
    return int(v) if v == int(v) else round(v, 4)


def slug(s):
    return re.sub(r"[^a-z0-9]+", "-", s.lower().replace("+", " plus ")).strip("-")


def parse(path):
    pre, filters = None, []
    for line in open(path, encoding="utf-8"):
        line = line.strip()
        if not line:
            continue
        m = PREAMP.match(line)
        if m:
            pre = num(m.group(1))
            continue
        m = FILTER.match(line)
        if not m:
            raise ValueError("unparsed line: " + line)
        if m.group(1) == "OFF":
            continue
        if m.group(2) not in OK_TYPES:
            raise ValueError("unknown filter type " + m.group(2))
        filters.append([m.group(2), num(m.group(3)), num(m.group(4)), num(m.group(5))])
    if pre is None or not filters:
        raise ValueError("missing preamp or filters")
    return pre, filters


def main(root):
    results = os.path.join(root, "results")
    models, failed = [], []
    for dp, _, fns in os.walk(results):
        for fn in fns:
            if not fn.endswith(" ParametricEQ.txt"):
                continue
            path = os.path.join(dp, fn)
            parts = os.path.relpath(path, results).split(os.sep)
            # [source, "<rig> <kind>" or "<kind>", model, file]
            if len(parts) != 4:
                failed.append((path, "unexpected layout"))
                continue
            source, kind_dir, model = parts[0], parts[1], parts[2]
            rig = None
            for k in KINDS:
                if kind_dir == k or kind_dir.endswith(" " + k):
                    rig = kind_dir[:-len(k)].strip() or None
                    kind_dir = k
                    break
            else:
                failed.append((path, "unknown kind " + kind_dir))
                continue
            try:
                pre, f = parse(path)
            except Exception as e:
                failed.append((path, str(e)))
                continue
            src = source if rig is None else "%s (%s)" % (source, rig)
            models.append({"id": slug(src + " " + model), "name": model, "src": src,
                           "kind": KINDS[kind_dir], "preamp": pre, "f": f})
    models.sort(key=lambda m: (m["name"].lower(), m["name"], m["src"].lower()))
    # Same source + name in two kinds (e.g. in-ear and over-ear): add the kind to the id.
    counts = Counter(m["id"] for m in models)
    for m in models:
        if counts[m["id"]] > 1:
            m["id"] += "-" + slug(m["kind"])
    ids = [m["id"] for m in models]
    dup = [i for i, c in Counter(ids).items() if c > 1]
    assert not dup, "duplicate ids: %r" % dup[:10]
    commit = subprocess.run(["git", "-C", root, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
    out = {"source": "github.com/jaakkopasanen/AutoEq", "licence": "MIT", "commit": commit,
           "fetched": "2026-12-06", "models": models}
    dest = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "autoeq", "autoeq.json")
    os.makedirs(os.path.dirname(dest), exist_ok=True)
    with open(dest, "w", encoding="utf-8") as fh:
        json.dump(out, fh, separators=(",", ":"), ensure_ascii=False)
    print("models:", len(models), "failed:", len(failed))
    print("by src:", dict(Counter(m["src"] for m in models)))
    print("by kind:", dict(Counter(m["kind"] for m in models)))
    for p, why in failed:
        print("FAILED", p, why)
    print("wrote", os.path.normpath(dest), os.path.getsize(dest), "bytes")


if __name__ == "__main__":
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    main(sys.argv[1])
