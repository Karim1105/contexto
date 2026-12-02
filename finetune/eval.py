#!/usr/bin/env python3
"""Held-out evaluation (500 Egyptian sentences never seen in training).
Scores chrF++ against references (human English / human Egyptian; Spanish refs are pivoted).
Usage: .venv/bin/python eval.py NAME model.gguf [lora.gguf]  → out/eval_NAME.json"""
import json, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import sacrebleu

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
sys.path.insert(0, str(ROOT / "bench"))
from run_bench import messages

name, model = sys.argv[1], sys.argv[2]
lora = sys.argv[3] if len(sys.argv) > 3 else None
PORT = 8091
held = [json.loads(l) for l in (HERE / "data/heldout.jsonl").read_text(encoding="utf-8").splitlines()]
held = [r for r in held if r.get("es")]
TASKS = {  # direction: (src lang, tgt lang, source field, reference field)
    "eg>en": ("ar-EG", "en", "egy", "en"),
    "eg>es": ("ar-EG", None, "egy", "es"),
    "es>eg": ("es", "ar-EG", "es", "egy"),
    "en>es": ("en", None, "en", "es"),  # regression guard: must not get worse
}


def call(c):
    body = {"messages": messages("hymt", c), "max_tokens": 200, "temperature": 0.0, "top_k": 1,
            "repeat_penalty": 1.05}
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", json.dumps(body).encode(),
                                 {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=120) as r:
        return json.load(r)["choices"][0]["message"]["content"].strip()


cmd = ["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=10G", str(ROOT / "tools/llama/llama-server"),
       "-m", model, "--port", str(PORT), "-ngl", "99", "-c", "4096", "-np", "4", "--jinja"]
if lora:
    cmd += ["--lora", lora]
srv = subprocess.Popen(cmd, stdout=open(HERE / f"out/eval_{name}.log", "w"), stderr=subprocess.STDOUT)
res = {}
try:
    for _ in range(240):
        try:
            urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
        except Exception:
            time.sleep(1)
    for task, (s, t, sf, rf) in TASKS.items():
        cases = [{"src": s, "tgt": t or r["es_variant"], "preset": "general", "text": r[sf]} for r in held]
        with ThreadPoolExecutor(4) as ex:
            hyps = list(ex.map(call, cases))
        refs = [r[rf] for r in held]
        chrf = sacrebleu.corpus_chrf(hyps, [refs], word_order=2).score
        res[task] = {"chrF++": round(chrf, 2), "samples": [
            {"src": c["text"], "ref": ref, "hyp": h} for c, ref, h in list(zip(cases, refs, hyps))[:25]]}
        print(f"{name} {task}: chrF++ {chrf:.2f}", flush=True)
finally:
    srv.terminate(); srv.wait(timeout=30)
(HERE / f"out/eval_{name}.json").write_text(json.dumps(res, ensure_ascii=False, indent=1), encoding="utf-8")
