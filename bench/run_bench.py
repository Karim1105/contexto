#!/usr/bin/env python3
"""Translation bake-off: runs every candidate GGUF through llama-server on the
test set and writes bench/results/<model>.json plus a side-by-side report.md.

Usage: python3 bench/run_bench.py [model_key ...]   (default: all present)
"""
import json, os, subprocess, sys, time, urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SERVER = ROOT / "tools/llama/llama-server"
RESULTS = ROOT / "bench/results"
PORT = 8089

SPEC = json.loads((ROOT / "app/assets/prompt_spec.json").read_text(encoding="utf-8"))
LANG, LANG_SHORT, PRESET, CORE = SPEC["lang"], SPEC["lang_short"], SPEC["preset"], SPEC["core"]

MODELS = {
    "hymt3-7b":   {"file": "Hy-MT3-7B-Q4_K_M.gguf", "fmt": "hymt", "ngl": 99},
    "hymt3-1.8b": {"file": "Hy-MT3-1.8B-Q8_0.gguf", "fmt": "hymt", "ngl": 99},
    "tgemma-4b":  {"file": "translategemma-4b-it.Q4_K_M.gguf", "fmt": "tgemma", "ngl": 99},
    "gemma4-12b": {"file": "gemma-4-12b-it-qat-q4_0.gguf", "fmt": "llm", "ngl": 99},
    # base 7B + our Egyptian LoRA (finetune/out/lora.gguf)
    "hymt3-7b-ft": {"file": "Hy-MT3-7B-Q4_K_M.gguf", "fmt": "hymt", "ngl": 99, "lora": "finetune/out/lora.gguf"},
}


def messages(fmt, c):
    src, tgt = LANG[c["src"]], LANG[c["tgt"]]
    style, ctx = PRESET[c["preset"]], c.get("context")
    if fmt == "hymt":  # Hy-MT "personalization" + background prompt format
        tasks = [f"The source text is {src}.", f"Use {tgt}.", f"The style must be {style}.", CORE]
        bg = f"[Background Information]\n{ctx}\n\n" if ctx else ""
        body = "\n".join(f"{i+1}. {t}" for i, t in enumerate(tasks))
        return [{"role": "user", "content": f"{bg}[Source Text]\n{c['text']}\n\n[Translation Tasks]\n{body}\n"
                 f"{len(tasks)+1}. Translate the [Source Text] into {LANG_SHORT[c['tgt']]}."}]
    if fmt == "tgemma":  # TranslateGemma's documented instruction, plus our extras
        extra = f" Target variety: {tgt}. Style: {style}." + (f" Context: {ctx}" if ctx else "")
        s, t = LANG_SHORT[c["src"]], LANG_SHORT[c["tgt"]]
        return [{"role": "user", "content":
                 f"You are a professional {s} to {t} translator. Your goal is to accurately convey the meaning "
                 f"and nuances of the original {s} text while adhering to {t} grammar, vocabulary, and cultural "
                 f"sensitivities.{extra} Produce only the {t} translation, without any additional explanations "
                 f"or commentary. Please translate the following {s} text into {t}:\n\n\n{c['text']}"}]
    sys_p = (f"You are an expert translator from {src} into {tgt}. Style: {style}. {CORE}"
             + (f"\nContext of the conversation: {ctx}" if ctx else ""))
    return [{"role": "system", "content": sys_p}, {"role": "user", "content": c["text"]}]


def post(path, payload, timeout=300):
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}{path}", json.dumps(payload).encode(),
                                 {"Content-Type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        return json.load(r)


def wait_ready(proc, secs=240):
    for _ in range(secs):
        if proc.poll() is not None:
            raise RuntimeError("llama-server exited")
        try:
            with urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2) as r:
                if r.status == 200:
                    return
        except Exception:
            pass
        time.sleep(1)
    raise RuntimeError("server not ready")


def run_model(key, cases):
    m = MODELS[key]
    path = ROOT / "models" / m["file"]
    if not path.exists():
        print(f"skip {key}: {path.name} missing"); return None
    log = open(RESULTS / f"{key}.server.log", "w")
    # Memory-capped scope so a runaway allocation can't freeze the laptop.
    cmd = ["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=11G", "-p", "MemorySwapMax=0",
           str(SERVER), "-m", str(path), "--port", str(PORT), "-ngl", str(m["ngl"]), "-c", "4096",
           "--jinja", "-np", "1"] + (["--lora", str(ROOT / m["lora"])] if m.get("lora") else [])
    proc = subprocess.Popen(cmd, stdout=log, stderr=subprocess.STDOUT)
    out = []
    try:
        wait_ready(proc)
        hymt = m["fmt"] == "hymt"
        for c in cases:
            payload = {"messages": messages(m["fmt"], c), "max_tokens": 400,
                       "temperature": 0.7 if hymt else 0.2, "top_p": 0.6 if hymt else 0.95,
                       "top_k": 20 if hymt else 40, "repeat_penalty": 1.05,
                       "chat_template_kwargs": {"enable_thinking": False}}
            t0 = time.time()
            try:
                r = post("/v1/chat/completions", payload)
                text = r["choices"][0]["message"]["content"].strip()
                tps = r.get("timings", {}).get("predicted_per_second")
            except Exception as e:
                text, tps = f"ERROR: {e}", None
            out.append({"id": c["id"], "out": text, "secs": round(time.time() - t0, 2), "tps": tps})
            print(f"[{key}] {c['id']}: {text[:90]}")
    finally:
        proc.terminate(); proc.wait(timeout=30)
    (RESULTS / f"{key}.json").write_text(json.dumps(out, ensure_ascii=False, indent=1))
    return out


def report(cases):
    res = {k: {r["id"]: r for r in json.loads((RESULTS / f"{k}.json").read_text())}
           for k in MODELS if (RESULTS / f"{k}.json").exists()}
    lines = ["# Bake-off outputs\n"]
    for k, rs in res.items():
        tps = [r["tps"] for r in rs.values() if r["tps"]]
        secs = [r["secs"] for r in rs.values()]
        lines.append(f"- **{k}**: avg {sum(secs)/len(secs):.2f}s/case, "
                     f"{(sum(tps)/len(tps) if tps else 0):.1f} tok/s")
    for c in cases:
        lines.append(f"\n## {c['id']} · {c['src']}→{c['tgt']} · {c['preset']}"
                     + (f" · ctx: {c['context']}" if c.get("context") else ""))
        lines.append(f"**Source:** {c['text']}  \n**Expect:** {c['expect']}")
        for k, rs in res.items():
            lines.append(f"- `{k}`: {rs.get(c['id'], {}).get('out', '—')}")
    (RESULTS / "report.md").write_text("\n".join(lines) + "\n")


if __name__ == "__main__":
    RESULTS.mkdir(parents=True, exist_ok=True)
    cases = [json.loads(l) for l in (ROOT / "bench/testset.jsonl").read_text().splitlines() if l.strip()]
    for key in (sys.argv[1:] or list(MODELS)):
        run_model(key, cases)
    report(cases)
    print("report:", RESULTS / "report.md")
