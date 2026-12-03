#!/usr/bin/env python3
"""pool.jsonl (+es) → data/train.jsonl of chat examples in the exact app prompt format.
Mix: EG→ES 45%, EG→EN 20%, ES→EG 15%, EN→EG 10%, MSA↔ES 10% (MADAR rows)."""
import json, random, re, sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "bench"))
from run_bench import messages

D = Path(__file__).parent / "data"
N = int(sys.argv[1]) if len(sys.argv) > 1 else 10500
random.seed(11)
def tidy(t):  # MADAR is tokenized ("word ." / "word ،"): undo that so the model doesn't learn it
    t = re.sub(r"\s+([.,!?;:؟،؛…])", r"\1", t)
    t = re.sub(r"([¿¡])\s+", r"\1", t)
    return re.sub(r"\s{2,}", " ", t).strip()


pool = [{k: tidy(v) if isinstance(v, str) else v for k, v in json.loads(l).items()}
        for l in (D / "pool.jsonl").read_text(encoding="utf-8").splitlines()]
has_es = [r for r in pool if r.get("es")]
madar_es = [r for r in has_es if r.get("msa")]


def ex(src, tgt, text, out, preset=None):
    c = {"src": src, "tgt": tgt, "preset": preset or random.choice(["friendly", "friendly", "general"]), "text": text}
    return {"messages": messages("hymt", c) + [{"role": "assistant", "content": out}]}


plan = [  # (share, source rows, builder)
    (0.45, has_es, lambda r: ex("ar-EG", r["es_variant"], r["egy"], r["es"])),
    (0.20, pool, lambda r: ex("ar-EG", "en", r["egy"], r["en"])),
    (0.15, has_es, lambda r: ex("es", "ar-EG", r["es"], r["egy"])),
    (0.10, pool, lambda r: ex("en", "ar-EG", r["en"], r["egy"])),
    (0.10, madar_es, lambda r: random.choice([ex("ar", r["es_variant"], r["msa"], r["es"], "general"),
                                              ex("es", "ar", r["es"], r["msa"], "general")])),
]
out = []
for share, rows, fn in plan:
    k = min(len(rows), int(N * share))
    out += [fn(r) for r in random.sample(rows, k)]
replay = D / "replay.jsonl"
if replay.exists():  # v2: keep the base model's preset/context/variant behaviour (anti-forgetting)
    rep = [json.loads(l) for l in replay.read_text(encoding="utf-8").splitlines()]
    out += rep
    print("replay examples mixed in:", len(rep))
random.shuffle(out)
with open(D / "train.jsonl", "w", encoding="utf-8") as f:
    for e in out:
        f.write(json.dumps(e, ensure_ascii=False) + "\n")
print("train examples:", len(out), "| rows with es:", len(has_es), "| madar with es:", len(madar_es))
