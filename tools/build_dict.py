#!/usr/bin/env python3
"""Build app/assets/dict.sqlite from Wiktionary (kaikki.org extracts, CC BY-SA)
and Tatoeba sentence pairs (CC BY 2.0 FR). Directions: es↔en, ar↔en (MSA +
Egyptian), es↔ar (pivoted through English glosses, labelled as such).
Usage: python3 tools/build_dict.py"""
import bz2, json, re, sqlite3, unicodedata
from collections import Counter, defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SRC = ROOT / "tools/dictsrc"
OUT = ROOT / "app/assets/dict.sqlite"
MAX_EXAMPLES = 120_000  # per direction, shortest first
DIAC = re.compile("[ً-ْٰـ]")


def norm(s):  # must match normalize() in app/lib/core/text_tools.dart
    s = DIAC.sub("", s.lower())
    s = re.sub("[إأآ]", "ا", s).replace("ى", "ي").replace("ة", "ه")
    s = "".join(c if unicodedata.category(c)[0] in "LN" else " " for c in s)
    return re.sub(r"\s+", " ", s).strip()


def gloss_keys(g):
    """'table (furniture); board' → ['table', 'board']"""
    g = re.sub(r"\([^)]*\)", "", g)
    keys = []
    for part in re.split(r"[;,]", g):
        k = re.sub(r"^(to|a|an|the)\s+", "", part.strip().lower()).strip(" .")
        if k and len(k.split()) <= 3 and not re.search(r"[^a-z' -]", k):
            keys.append(k)
    return keys


def read_kaikki(path, label=""):
    """→ list of (word, pos, [glosses]) with form-of / inflection entries skipped."""
    out = []
    with open(path, encoding="utf-8") as f:
        for line in f:
            e = json.loads(line)
            glosses = []
            for s in e.get("senses", []):
                if s.get("form_of") or "form-of" in s.get("tags", []) or not s.get("glosses"):
                    continue
                glosses.append(s["glosses"][-1])
            if glosses and e.get("word"):
                out.append((e["word"], (label + e.get("pos", "")).strip(), glosses[:8]))
    return out


def word_freq():
    """Corpus frequencies (Tatoeba + the Egyptian/MSA fine-tune corpora) to rank common words first."""
    freq = Counter()
    for code in ("spa", "ara"):
        with bz2.open(SRC / f"{code}_sentences.tsv.bz2", "rt", encoding="utf-8") as f:
            for l in f:
                parts = l.rstrip("\n").split("\t")
                if len(parts) >= 3:
                    freq.update(norm(parts[2]).split())
    pool = ROOT / "finetune/data/pool.jsonl"
    if pool.exists():
        for l in pool.open(encoding="utf-8"):
            r = json.loads(l)
            freq.update(norm(r["egy"] + " " + r.get("msa", "")).split())
    return freq


def base_pos(pos):
    return pos.replace("Egyptian · ", "").split(" ")[0]


def main():
    freq = word_freq()
    spanish = read_kaikki(SRC / "spanish.jsonl")
    arabic = read_kaikki(SRC / "arabic.jsonl") + read_kaikki(SRC / "egyptian.jsonl", "Egyptian · ")
    print("lemmas: es", len(spanish), "ar", len(arabic))

    OUT.unlink(missing_ok=True)
    db = sqlite3.connect(OUT)
    db.executescript("""
      CREATE TABLE entries(word TEXT, norm TEXT, lang TEXT, tgt TEXT, pos TEXT, senses TEXT, freq INTEGER);
      CREATE VIRTUAL TABLE examples USING fts5(src, tgt, src_lang UNINDEXED, tgt_lang UNINDEXED,
        tokenize='unicode61 remove_diacritics 2');
    """)
    rows = []
    inv = {"es": defaultdict(list), "ar": defaultdict(list)}
    for lang, data in (("es", spanish), ("ar", arabic)):
        for word, pos, glosses in data:
            rows.append((word, norm(word), lang, "en", pos, "\u001f".join(glosses), freq[norm(word)]))
            for rank, g in enumerate(glosses):
                for k in gloss_keys(g):
                    # common words first, then primary senses, then shorter words
                    inv[lang][k].append((-freq[norm(word)], rank, len(word), word, base_pos(pos)))
    # English → es / ar by inverting glosses (best-ranked senses first)
    for lang in ("es", "ar"):
        for k, ws in inv[lang].items():
            seen, words = set(), []
            for *_, w, _p in sorted(ws):
                if w not in seen:
                    seen.add(w); words.append(w)
            rows.append((k, norm(k), "en", lang, "", "\u001f".join(words[:10]), 0))
    # es ↔ ar through the English meaning of the first two senses
    for src, data, other in (("es", spanish, "ar"), ("ar", arabic, "es")):
        for word, pos, glosses in data:
            cands = []
            for g in glosses[:2]:
                for k in gloss_keys(g):
                    cands += [w for *_, w, p in sorted(inv[other].get(k, [])) if p == base_pos(pos)][:3]
            cands = list(dict.fromkeys(cands))[:8]
            if cands:
                rows.append((word, norm(word), src, other, (pos + " · via English").strip(" ·"), "\u001f".join(cands),
                             freq[norm(word)]))
    db.executemany("INSERT INTO entries VALUES (?,?,?,?,?,?,?)", rows)
    db.execute("CREATE INDEX ix ON entries(lang, tgt, norm)")
    print("entries", len(rows))

    # Tatoeba examples
    links = {}
    for name, a, b in (("spa-eng", "es", "en"), ("ara-eng", "ar", "en"), ("ara-spa", "ar", "es")):
        with bz2.open(SRC / f"{name}_links.tsv.bz2", "rt", encoding="utf-8") as f:
            links[(a, b)] = [tuple(l.split("\t")[:2]) for l in f if "\t" in l]
    need = {i.strip() for pairs in links.values() for p in pairs for i in p}
    text = {}
    for code in ("eng", "spa", "ara"):
        with bz2.open(SRC / f"{code}_sentences.tsv.bz2", "rt", encoding="utf-8") as f:
            for l in f:
                parts = l.rstrip("\n").split("\t")
                if len(parts) >= 3 and parts[0] in need:
                    text[parts[0]] = parts[2]
    n = 0
    for (a, b), pairs in links.items():
        ex = [(text[x.strip()], text[y.strip()]) for x, y in pairs if x.strip() in text and y.strip() in text]
        ex = sorted({e for e in ex if len(e[0]) <= 120}, key=lambda e: len(e[0]))[:MAX_EXAMPLES]
        db.executemany("INSERT INTO examples VALUES (?,?,?,?)", [(s, t, a, b) for s, t in ex])
        db.executemany("INSERT INTO examples VALUES (?,?,?,?)", [(t, s, b, a) for s, t in ex])
        n += 2 * len(ex)
        print(f"examples {a}<->{b}: {len(ex)}")
    db.execute("INSERT INTO examples(examples) VALUES('optimize')")
    db.commit(); db.execute("VACUUM"); db.close()
    print(f"wrote {OUT} ({OUT.stat().st_size/1e6:.1f} MB), {n} example rows")


if __name__ == "__main__":
    main()
