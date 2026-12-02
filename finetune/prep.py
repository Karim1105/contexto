#!/usr/bin/env python3
"""Clean ArzEn-MultiGenre + MADAR (Cairo/MSA/English) → data/pool.jsonl and data/heldout.jsonl."""
import csv, json, random, re, glob
import pyarrow.parquet as pq
from pathlib import Path

D = Path(__file__).parent / "data"
BIDI = re.compile(r"[‎‏‪-‮⁦-⁩]")


def clean(s):
    return re.sub(r"\s+", " ", BIDI.sub("", s or "")).strip()


def ok(eg, en):
    a, b = len(eg.split()), len(en.split())
    return 3 <= a <= 60 and 2 <= b <= 80 and 0.6 <= b / a <= 2.6 and not re.search(r"[A-Za-z]{4,}", eg)


rows, seen = [], set()
for r in csv.DictReader(open(D / "arzen.csv", encoding="utf-8")):
    eg, en = clean(r["EGY"]), clean(r["ENG"])
    if ok(eg, en) and eg not in seen:
        seen.add(eg); rows.append({"egy": eg, "en": en, "src": "arzen"})
madar_test = []
for f in sorted(glob.glob(str(D / "madar_*.parquet"))):
    for r in pq.read_table(f).to_pylist():
        eg, en, msa = clean(r["Cairo"]), clean(r["English"]), clean(r["MSA"])
        if not (ok(eg, en) and msa) or eg in seen:
            continue
        seen.add(eg)
        item = {"egy": eg, "en": en, "msa": msa, "src": "madar"}
        (madar_test if "test" in r["split"] else rows).append(item)

random.seed(7)
random.shuffle(rows)
arz = [r for r in rows if r["src"] == "arzen"]
held = arz[:300] + madar_test[:200]
held_ids = {r["egy"] for r in held}
pool = [r for r in rows if r["egy"] not in held_ids]
for name, data in (("pool", pool), ("heldout", held)):
    with open(D / f"{name}.jsonl", "w", encoding="utf-8") as f:
        for r in data:
            f.write(json.dumps(r, ensure_ascii=False) + "\n")
print(f"pool {len(pool)} (arzen {sum(r['src']=='arzen' for r in pool)}, madar {sum(r['src']=='madar' for r in pool)}), heldout {len(held)}")
