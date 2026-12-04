#!/usr/bin/env python3
"""Teacher translations for distilling the 1.8B: the 7B (+ Egyptian adapter for Egyptian
requests, exactly like the app) translates Gemma-written and pool sentences with the app's
own prompts, greedy. Obvious failures are filtered out. Resumable.
Output: data/lite_train.jsonl  {"id", "dir", "messages": [user, assistant]}"""
import json, random, re, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "bench/reverse"))
import run as H  # prompt builders shared with the benchmark (mirror of app/lib/core/spec.dart)

D = ROOT / "finetune/data"
OUT = D / "lite_train.jsonl"
PORT = 8094
random.seed(31)
PROMPT = H.CONFIGS["final"]["prompt"]
CONTEXTS = {
    "formal": ["Email to a university professor", "Official letter to a government office"],
    "business": ["Email to a client about an order", "Message to a colleague at work"],
    "political": ["News article about parliament", "Statement from a foreign ministry"],
    "friendly": ["Chat between close friends", "Text message to a sibling"],
    "medical": ["Doctor's notes about a patient"],
    "legal": ["Clause in a rental contract"],
    "academic": ["Abstract of a research paper"],
    "technical": ["User manual for a phone app"],
    "general": ["Conversation at a restaurant", "Tourist asking for directions"],
}
PRESETS = ["general"] * 4 + ["friendly"] * 3 + ["formal", "business", "political", "medical", "legal", "academic", "technical"]
ESV = ["es-ES", "es-419"]


def tidy(t):  # MADAR is tokenized ("word ." / "word ،")
    t = re.sub(r"\s+([.,!?;:؟،؛…])", r"\1", t)
    t = re.sub(r"([¿¡])\s+", r"\1", t)
    return re.sub(r"\s{2,}", " ", t).strip()


def requests():
    held = {json.loads(l)["text"] for f in (ROOT / "bench/reverse/cases.jsonl", ROOT / "bench/testset.jsonl")
            for l in f.read_text().splitlines() if l.strip()}
    gen = [json.loads(l) for l in (D / "lite_sources.jsonl").read_text().splitlines() if l.strip()]
    gen = [g for g in {g["text"]: g for g in gen}.values() if g["text"] not in held]
    pool = [{k: tidy(v) if isinstance(v, str) else v for k, v in json.loads(l).items()}
            for l in (D / "pool.jsonl").read_text().splitlines()]
    random.shuffle(gen); random.shuffle(pool)
    out = []

    def add(src, tgt, text, preset=None):
        preset = preset or random.choice(PRESETS)
        c = {"src": src, "tgt": tgt, "preset": preset, "text": text}
        if random.random() < 0.3:
            c["context"] = random.choice(CONTEXTS[preset])
        out.append(c)

    es_gen = [g for g in gen if g["lang"] == "es"]
    for i, g in enumerate(es_gen):  # every Spanish sentence into English, most also into an Arabic
        add("es", "en", g["text"], g["preset"])
        if i % 3 != 2:
            add("es", "ar" if i % 2 else "ar-EG", g["text"], g["preset"] if i % 2 else random.choice(["friendly", "general", g["preset"]]))
    for g in gen:
        if g["lang"] == "en":
            add("en", random.choice(ESV), g["text"], g["preset"])
        elif g["lang"] == "ar":
            add("ar", random.choice(ESV), g["text"], g["preset"])
    es_pool = [r for r in pool if r.get("es")]
    for r in es_pool[:1600]:
        add("es", random.choice(["en", "ar", "ar-EG", "ar-EG"]), r["es"], random.choice(["general", "friendly", None]))
    for r in pool[:1400]:
        add("en", random.choice(ESV), r["en"])
    for r in [r for r in pool if r.get("msa")][:1200]:
        add("ar", random.choice(ESV), r["msa"])
    for r in pool[1400:4000]:
        add("ar-EG", random.choice(ESV), r["egy"], random.choice(["friendly", "general", "friendly", None]))
    for i, c in enumerate(out):
        c["id"] = i
    return out


AR = re.compile("[ء-ي]"); LA = re.compile(r"[A-Za-zÀ-ÿ]")
ES_W = set("el la los las que qué y de del en por para con una es está son pero lo se mi tu su al muy yo".split())
EN_W = set("the and of to is are you it that for with on my your this was be i not but he she we they".split())
HARAKAT = re.compile("[ً-ْ]")


def bad(out, c):  # mirror of looksWrong() in app/lib/core/text_tools.dart, plus shape checks
    t = out.strip()
    if not t or re.match(r"\s*(\[?source text\]?|the source text|translation:|النص الأصلي)", t, re.I) or "[Translation Tasks]" in t:
        return True
    if t.count("\n") != c["text"].count("\n") or H.norm(t) == H.norm(c["text"]):
        return True
    if not 0.35 <= len(t) / max(1, len(c["text"])) <= 2.6:
        return True
    ar, la = len(AR.findall(t)), len(LA.findall(t))
    if c["tgt"].startswith("ar"):
        return la > ar * 0.3
    if ar:
        return True
    w = H.norm(t).split()
    es, en = sum(x in ES_W for x in w), sum(x in EN_W for x in w)
    return (es >= 2 and es > en) if c["tgt"] == "en" else (en >= 2 and en > es)


def gen(c):
    for _ in range(3):
        try:
            out = H.gen(H.CONFIGS["final"], c, 1)
            break
        except Exception:
            time.sleep(3)
    else:
        return None
    if c["tgt"].startswith("ar"):
        letters = len(AR.findall(out))
        if letters and len(HARAKAT.findall(out)) > letters * 0.4:
            out = HARAKAT.sub("", out)
    ok = not bad(out, c)
    return {"id": c["id"], "dir": f"{c['src']}>{c['tgt']}", "ok": ok,
            "messages": [{"role": "user", "content": PROMPT(c)}, {"role": "assistant", "content": out}]}


def main():
    reqs = requests()
    done = set()
    if OUT.exists():
        done = {json.loads(l)["id"] for l in OUT.read_text().splitlines() if l.strip()}
    todo = [c for c in reqs if c["id"] not in done]
    print(f"{len(reqs)} requests, {len(todo)} to do", flush=True)
    H.PORT = PORT
    srv = subprocess.Popen(["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=11G", "-p", "MemorySwapMax=0",
                            str(ROOT / "tools/llama/llama-server"), "-m", str(ROOT / "models/Hy-MT3-7B-Q4_K_M.gguf"),
                            "--port", str(PORT), "-dev", "Vulkan1", "-ngl", "99", "-c", "4096", "-np", "4", "--jinja",
                            "--lora", str(ROOT / "finetune/out/egypt-lora-v2.gguf"), "--lora-init-without-apply"],
                           stdout=open(D / "lite_train.server.log", "w"), stderr=subprocess.STDOUT)
    try:
        for _ in range(240):
            if srv.poll() is not None:
                sys.exit("teacher server exited, see data/lite_train.server.log")
            try:
                urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
            except Exception:
                time.sleep(1)
        t0 = time.time(); kept = 0
        with ThreadPoolExecutor(4) as ex, open(OUT, "a") as f:
            for i, r in enumerate(ex.map(gen, todo), 1):
                if r:
                    f.write(json.dumps(r, ensure_ascii=False) + "\n"); kept += r["ok"]
                if i % 200 == 0:
                    f.flush(); el = time.time() - t0
                    print(f"{i}/{len(todo)} ok {kept} | {el/60:.0f} min, eta {el/i*(len(todo)-i)/60:.0f} min", flush=True)
    finally:
        srv.terminate(); srv.wait(timeout=30)


if __name__ == "__main__":
    main()
