#!/usr/bin/env python3
"""Reverse-direction (ES -> EN/AR/AR-EG) and round-trip harness.

Runs the 7B + Egyptian adapter (applied per request, like the app) through llama-server
with several prompt/sampling configs, and writes results/<config>.json.
Usage: python3 bench/reverse/run.py CONFIG [CONFIG ...]
"""
import json, re, subprocess, sys, time, unicodedata, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
OUT = HERE / "results"
PORT = 8091
import os
LITE = os.environ.get("LITE") == "1"
MODEL = os.environ.get("LITE_MODEL", "Hy-MT3-1.8B-Q8_0.gguf") if LITE else "Hy-MT3-7B-Q4_K_M.gguf"
TAG = os.environ.get("TAG", "lite_" if LITE else "")
SPEC = json.loads((ROOT / "app/assets/prompt_spec.json").read_text())
IDIOMS = json.loads((ROOT / "app/assets/idioms.json").read_text())
LANG, SHORT, PRESET, CORE = SPEC["lang"], SPEC["lang_short"], SPEC["preset"], SPEC["core"]


def norm(s):
    s = s.lower()
    s = re.sub("[ً-ْٰـ]", "", s)
    s = re.sub("[إأآ]", "ا", s).replace("ى", "ي").replace("ة", "ه")
    return re.sub(r"[^\w]+", " ", s).strip()


def base(l): return l.split("-")[0]


def matches(text, src, tgt, key=None):
    n = f" {norm(text)} "
    hits = []
    for e in IDIOMS:
        if base(e["lang"]) != base(src): continue
        tr = e["tr"].get(key(tgt) if key else base(tgt)) or e["tr"].get(base(tgt))
        if not tr: continue
        for p in sorted(e["phrases"], key=len, reverse=True):
            if f" {norm(p)} " in n:
                hits.append((p, tr.split(" / ")[0].split(" (")[0])); break
    seen, out = set(), []
    for p, m in hits:
        if m not in seen: seen.add(m); out.append((p, m))
    return out


def hymt(c, tasks_core, hints, src_desc=None):
    tasks = [f"The source text is {src_desc or LANG[c['src']]}.", f"Use {LANG[c['tgt']]}.",
             f"The style must be {PRESET[c['preset']]}."]
    if hints: tasks.append("Use these translations where they fit: " + "; ".join(hints) + ".")
    tasks.append(tasks_core)
    bg = f"[Background Information]\n{c['context']}\n\n" if c.get("context") else ""
    body = "\n".join(f"{i+1}. {t}" for i, t in enumerate(tasks))
    return f"{bg}[Source Text]\n{c['text']}\n\n[Translation Tasks]\n{body}\n{len(tasks)+1}. Translate the [Source Text] into {SHORT[c['tgt']]}."


def p_app(c):  # exactly what the app sends today
    h = [f'translate "{p}" as "{m}"' for p, m in matches(c["text"], c["src"], c["tgt"])]
    return hymt(c, CORE, h)


def p_plain(c):  # Hy-MT's documented minimal prompt
    name = {"ar-EG": "Egyptian Arabic", "ar": "Arabic"}.get(c["tgt"], SHORT[c["tgt"]])
    ctx = f"{c['context']}\n\n" if c.get("context") else ""
    return f"{ctx}Translate the following segment into {name}, without additional explanation.\n\n{c['text']}"


TO_ES_CORE = CORE
FROM_ES_CORE = ("Spanish usually drops subject pronouns: work out who does what from the verb endings and "
    "pronouns (le/lo/la = him, her or it; usted = formal you) and keep person, number and gender exactly as "
    "in the source. Keep the tone: never make it ruder or more vulgar than the source. Never add greetings, names or forms of address that are not in the source. "
    "Translate the meaning, not word by word: replace Spanish idioms and slang from Spain or Latin America "
    "with a natural equivalent, keep names and numbers unchanged, and output ONLY the translation.")
TGT_NOTE = {"en": " Use neutral English that reads naturally in both the US and the UK.", "ar": " Write Modern Standard Arabic only, with no dialect words.",
            "ar-EG": " Write it the way Egyptians speak, not Modern Standard Arabic."}


def hints_v2(c):
    out = []
    for e in IDIOMS:
        if base(e["lang"]) != base(c["src"]): continue
        tr = e["tr"].get(c["tgt"]) if c["tgt"] == "ar-EG" else e["tr"].get(base(c["tgt"]))
        if not tr: continue
        n = f" {norm(c['text'])} "
        for p in sorted(e["phrases"], key=len, reverse=True):
            if f" {norm(p)} " in n:
                tr = tr.split(" / ")[0]
                out.append(f'"{p}" is {e["region"]} slang for "{tr}"' if e.get("region") else f'"{p}" is an idiom meaning "{tr}"'); break
    return out


def p_v2(c, eg_old_core=False):
    if c["src"] == "es":
        core = CORE if (eg_old_core and c["tgt"] == "ar-EG") else FROM_ES_CORE + TGT_NOTE.get(c["tgt"], "")
        tasks = [f"The source text is Spanish (from Spain or Latin America).", f"Use {LANG[c['tgt']]}.",
                 f"The style must be {PRESET[c['preset']]}."]
    else:
        return p_app(c)  # into Spanish: unchanged
        core = TO_ES_CORE
        tasks = [f"The source text is {LANG[c['src']]}.", f"Use {LANG[c['tgt']]}.", f"The style must be {PRESET[c['preset']]}."]
    h = hints_v2(c)
    if h: tasks.append("Known expressions (express the meaning, inflected to fit the sentence): " + "; ".join(h) + ".")
    tasks.append(core)
    bg = f"[Background Information]\n{c['context']}\n\n" if c.get("context") else ""
    body = "\n".join(f"{i+1}. {t}" for i, t in enumerate(tasks))
    return f"{bg}[Source Text]\n{c['text']}\n\n[Translation Tasks]\n{body}\n{len(tasks)+1}. Translate the [Source Text] into {SHORT[c['tgt']]}."


CONFIGS = {
    "final":    {"prompt": lambda c: p_v2(c, True), "temp": 0.0, "top_p": 1.0, "top_k": 1},
    "v3":       {"prompt": lambda c: p_v2(c, True), "temp": 0.0, "top_p": 1.0, "top_k": 1},
    "v2":       {"prompt": p_v2, "temp": 0.0, "top_p": 1.0, "top_k": 1},
    "v2_egold": {"prompt": lambda c: p_v2(c, True), "temp": 0.0, "top_p": 1.0, "top_k": 1},
    "app":      {"prompt": p_app, "temp": 0.7, "top_p": 0.6, "top_k": 20},
    "app_t0":   {"prompt": p_app, "temp": 0.0, "top_p": 1.0, "top_k": 1},
    "plain_t0": {"prompt": p_plain, "temp": 0.0, "top_p": 1.0, "top_k": 1},
}


def post(path, payload):
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}{path}", json.dumps(payload).encode(),
                                 {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=300) as r:
        return json.load(r)


def gen(cfg, c, seed):
    lora = [] if LITE else [{"id": 0, "scale": 1.0 if "ar-EG" in (c["src"], c["tgt"]) else 0.0}]
    r = post("/v1/chat/completions", {
        "messages": [{"role": "user", "content": cfg["prompt"](c)}], "max_tokens": 400,
        "temperature": cfg["temp"], "top_p": cfg["top_p"], "top_k": cfg["top_k"], "repeat_penalty": 1.05,
        "seed": seed, "lora": lora, "chat_template_kwargs": {"enable_thinking": False}})
    return r["choices"][0]["message"]["content"].strip()


def cases():
    rev = [json.loads(l) for l in (HERE / "cases.jsonl").read_text().splitlines() if l.strip()]
    out = [dict(c, src="es", tgt=t, key=f"{c['id']}>{t}") for c in rev for t in c["tgts"]]
    fwd = [json.loads(l) for l in (ROOT / "bench/testset.jsonl").read_text().splitlines() if l.strip()]
    rt = [c for c in fwd if c["src"] != "es"]
    return out, rt


def main(names):
    OUT.mkdir(exist_ok=True)
    log = open(OUT / "server.log", "w")
    cmd = ["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=11G", "-p", "MemorySwapMax=0",
           str(ROOT / "tools/llama/llama-server"), "-m", str(ROOT / "models" / MODEL) if "/" not in MODEL else MODEL,
           "--port", str(PORT), "-ngl", "99", "-c", "4096", "--jinja", "-np", "1",
           ] + ([] if LITE else ["--lora", str(ROOT / "finetune/out/egypt-lora-v2.gguf"), "--lora-init-without-apply"])
    proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
    try:
        for _ in range(240):
            try:
                urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
            except Exception: time.sleep(1)
        rev, rt = cases()
        for name in names:
            cfg = CONFIGS[name]
            seeds = [1, 2] if cfg["temp"] > 0 else [1]
            res = {}
            t0 = time.time()
            for c in rev:
                res[c["key"]] = [gen(cfg, c, s) for s in seeds]
            for c in rt:  # forward to Spanish, then flip back exactly like the app's swap button
                fw = gen(cfg, c, 1)
                back = dict(c, src="es", tgt=c["src"], text=fw, context=c.get("context"))
                res[f"rt:{c['id']}"] = [fw] + [gen(cfg, back, s) for s in seeds]
            (OUT / f"{TAG}{name}.json").write_text(json.dumps(res, ensure_ascii=False, indent=1))
            print(f"{name}: {len(res)} items in {time.time()-t0:.0f}s", flush=True)
    finally:
        proc.terminate(); proc.wait(timeout=30)


if __name__ == "__main__":
    main(sys.argv[1:])
