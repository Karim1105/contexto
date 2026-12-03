#!/usr/bin/env python3
"""Self-distillation 'replay' data: the BASE model's own outputs for non-Egyptian
directions across every preset, both Spanish variants and realistic contexts.
Mixed into training so the fine-tune keeps formality/context/variant control.
Output: data/replay.jsonl ({"messages": [...]} like train.jsonl)"""
import json, random, re, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "bench"))
from run_bench import messages, PRESET

D = Path(__file__).parent / "data"
PORT = 8092
random.seed(23)
CONTEXTS = {
    "formal": ["Email to a university professor", "Official letter to a government office"],
    "business": ["Email to a client about an order", "Message to a colleague at work"],
    "political": ["News article about parliament", "Statement from a foreign ministry"],
    "friendly": ["Chat between close friends", "Text message to a sibling"],
    "medical": ["Doctor's notes about a patient"],
    "legal": ["Clause in a rental contract"],
    "academic": ["Abstract of a research paper"],
    "technical": ["User manual for a phone app"],
    "general": ["Conversation at a restaurant", "Tourist asking for directions", ""],
}

pool = [json.loads(l) for l in (D / "pool.jsonl").read_text(encoding="utf-8").splitlines()]
random.shuffle(pool)
en = [r["en"] for r in pool][:2600]
msa = [r["msa"] for r in pool if r.get("msa")][:1500]
es = [r["es"] for r in pool if r.get("es")][:1500]
cases = []
for text in en:
    cases.append(("en", random.choice(["es-ES", "es-419"]), text))
for text in msa:
    cases.append(("ar", random.choice(["es-ES", "es-419"]), text))
for i, text in enumerate(es):
    cases.append(("es", "en" if i % 2 else "ar", text))
reqs = []
for src, tgt, text in cases:
    preset = random.choice(list(PRESET))
    ctx = random.choice(CONTEXTS[preset]) if random.random() < 0.4 else ""
    c = {"src": src, "tgt": tgt, "preset": preset, "text": text}
    if ctx:
        c["context"] = ctx
    reqs.append(c)


def gen(c):
    body = {"messages": messages("hymt", c), "max_tokens": 200, "temperature": 0.3, "top_p": 0.6,
            "top_k": 20, "repeat_penalty": 1.05}
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", json.dumps(body).encode(),
                                 {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=120) as r:
            out = json.load(r)["choices"][0]["message"]["content"].strip()
    except Exception:
        return None
    if "\n" in out or not (0.5 <= len(out) / max(1, len(c["text"])) <= 2.2):
        return None
    return {"messages": messages("hymt", c) + [{"role": "assistant", "content": out}]}


srv = subprocess.Popen(["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=10G",
                        str(ROOT / "tools/llama/llama-server"), "-m", str(ROOT / "models/Hy-MT3-7B-Q4_K_M.gguf"),
                        "--port", str(PORT), "-ngl", "99", "-c", "4096", "-np", "4", "--jinja"],
                       stdout=open(D / "replay.server.log", "w"), stderr=subprocess.STDOUT)
try:
    for _ in range(240):
        try:
            urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
        except Exception:
            time.sleep(1)
    with ThreadPoolExecutor(4) as ex:
        out = [x for x in ex.map(gen, reqs) if x]
finally:
    srv.terminate(); srv.wait(timeout=30)
with open(D / "replay.jsonl", "w", encoding="utf-8") as f:
    for e in out:
        f.write(json.dumps(e, ensure_ascii=False) + "\n")
print("replay examples:", len(out), "/", len(reqs))
