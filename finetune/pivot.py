#!/usr/bin/env python3
"""Add Spanish to pool/heldout by translating the HUMAN English side with the base 7B
(EN→ES is its strongest direction). Resumable: skips rows that already have 'es'.
Usage: pivot.py data/pool.jsonl [limit]"""
import json, subprocess, sys, time, zlib, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "bench"))
from run_bench import messages  # same prompt format as the app/bench

PORT = 8090
path = Path(sys.argv[1]); limit = int(sys.argv[2]) if len(sys.argv) > 2 else 10**9
all_rows = [json.loads(l) for l in path.read_text(encoding="utf-8").splitlines()]
rows = all_rows[:limit]


def variant(r):  # deterministic split between Spain and LatAm Spanish
    return "es-ES" if zlib.crc32(r["egy"].encode()) % 2 else "es-419"


def tr(r):
    if r.get("es"):
        return r
    v = variant(r)
    c = {"src": "en", "tgt": v, "preset": "general", "text": r["en"]}
    body = {"messages": messages("hymt", c), "max_tokens": 200, "temperature": 0.3,
            "top_p": 0.6, "top_k": 20, "repeat_penalty": 1.05}
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions",
                                 json.dumps(body).encode(), {"Content-Type": "application/json"})
    for _ in range(3):
        try:
            with urllib.request.urlopen(req, timeout=120) as resp:
                out = json.load(resp)["choices"][0]["message"]["content"].strip()
            ratio = len(out) / max(1, len(r["en"]))
            if 0.6 <= ratio <= 2.0 and "\n" not in out:
                r["es"], r["es_variant"] = out, v
            return r
        except Exception:
            time.sleep(2)
    return r


srv = subprocess.Popen(["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=10G",
                        str(ROOT / "tools/llama/llama-server"), "-m", str(ROOT / "models/Hy-MT3-7B-Q4_K_M.gguf"),
                        "--port", str(PORT), "-ngl", "99", "-c", "4096", "-np", "4", "--jinja"],
                       stdout=open(path.with_suffix(".server.log"), "w"), stderr=subprocess.STDOUT)
try:
    for _ in range(240):
        try:
            urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
        except Exception:
            time.sleep(1)
    t0 = time.time()
    with ThreadPoolExecutor(4) as ex:
        for i, _ in enumerate(ex.map(tr, rows), 1):
            if i % 500 == 0:
                print(f"{i}/{len(rows)} {time.time()-t0:.0f}s", flush=True)
                path.write_text("".join(json.dumps(x, ensure_ascii=False) + "\n" for x in all_rows), encoding="utf-8")
finally:
    srv.terminate(); srv.wait(timeout=30)
path.write_text("".join(json.dumps(x, ensure_ascii=False) + "\n" for x in all_rows), encoding="utf-8")
print("with es:", sum(1 for r in rows if r.get("es")), "/", len(rows))
