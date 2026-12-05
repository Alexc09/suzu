# AutoEq asset builder

`build_autoeq_asset.py` builds `assets/autoeq/autoeq.json`: every parametric EQ preset
(`* ParametricEQ.txt`) from the AutoEq results database, in a compact JSON file the app bundles.

Data: AutoEq by Jaakko Pasanen (MIT licence), https://github.com/jaakkopasanen/AutoEq
Built from commit `7ae0f56d53074872b028649617a22bbb4232feb7` (fetched 2026-12-06).

Rerun:

```
git clone --depth 1 --filter=blob:none --sparse https://github.com/jaakkopasanen/AutoEq.git /path/to/AutoEq
git -C /path/to/AutoEq sparse-checkout set --no-cone '/results/**/*ParametricEQ.txt'
python3 -I tool/autoeq/build_autoeq_asset.py /path/to/AutoEq
```

Notes: OFF filters are skipped. Where a source has a measurement rig folder (for example
`crinacle/GRAS 43AG-7`), `src` is `crinacle (GRAS 43AG-7)`. Kinds: over-ear, in-ear, earbud
map to Over-ear, In-ear, Earbud. Update the commit above when the data is refreshed.
