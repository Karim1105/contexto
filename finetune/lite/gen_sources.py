#!/usr/bin/env python3
"""Natural source sentences for distilling the 1.8B, written by Gemma 4 12B (local).
The pool's Spanish is machine-translated from English (stiff, no slang), and the weak spot
of the 1.8B is real Spanish input, so most of this is regional Spanish across registers.
Resumable: appends to data/lite_sources.jsonl and skips finished jobs.
Output rows: {"job", "lang": es|en|ar, "variety", "preset", "text"}"""
import json, random, re, subprocess, sys, time, urllib.request
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "finetune/data/lite_sources.jsonl"
PORT = 8093
random.seed(7)

TOPICS = ["food and cooking", "family", "work and the office", "money and prices", "travel and transport",
          "football and sport", "health", "the weather", "studies and exams", "housing and rent",
          "shopping", "technology and phones", "music and concerts", "friendship and dating", "politics",
          "the economy", "a neighbour", "a wedding", "a job interview", "a car breakdown", "holidays",
          "a birthday party", "a doctor's appointment", "a bank problem", "a delayed flight", "a new flat",
          "social media", "a film or series", "a restaurant", "an argument", "moving house", "pets"]
REG = {  # preset -> what to write
    "friendly": "texts and chat messages between close friends: casual, with the real slang, idioms and filler words people use there",
    "general": "everyday conversation (shops, family, plans, small talk), the way people really talk",
    "general2": "everyday speech that naturally uses common idioms and set expressions of the region",
    "formal": "polite formal requests, complaints and letters to strangers or officials",
    "business": "work emails, meetings and business correspondence",
    "political": "news reports and political commentary from newspapers and TV",
    "medical": "doctor-patient conversations, symptoms and clinical notes",
    "legal": "contracts, legal notices, terms and court news",
    "academic": "university lectures, essays and research abstracts",
    "technical": "tech support, software and device instructions",
}
ES = ["Spain (Madrid)", "Spain (Andalusia)", "Mexico", "Argentina (Buenos Aires, voseo)", "Colombia", "Chile",
      "Peru", "the Caribbean (Cuba, Puerto Rico, Dominican Republic)", "Venezuela"]
EN = ["the United States", "the United Kingdom"]
LANG_NAME = {"es": "Spanish", "en": "English", "ar": "Modern Standard Arabic (فصحى)"}


def jobs():
    out = []
    for v in ES:
        for preset in REG:
            for t in random.sample(TOPICS, 2):
                out.append(("es", v, preset, t))
    for v in EN:
        for preset in REG:
            for t in random.sample(TOPICS, 2):
                out.append(("en", v, preset, t))
    for preset in [p for p in REG if p not in ("friendly", "general2")]:
        for t in random.sample(TOPICS, 3):
            out.append(("ar", "the Arab world", preset, t))
    return out


def prompt(lang, variety, preset, topic):
    who = f"someone from {variety}" if lang != "ar" else "an educated Arab writer"
    return (f"Write 15 varied sentences in {LANG_NAME[lang]} as {who} would really write them. "
            f"Kind of text: {REG[preset]}. Topic: {topic}. "
            "Mix lengths from 4 to 40 words; include questions, statements with dropped subjects, "
            "people of both genders, numbers or names where natural, and a few two- or three-sentence passages. "
            "Do not number them and do not explain anything. Output only a JSON array of 15 strings.")


def ask(job):
    lang, variety, preset, topic = job
    body = {"messages": [{"role": "user", "content": prompt(*job)}], "max_tokens": 1800, "temperature": 0.9,
            "top_p": 0.95, "chat_template_kwargs": {"enable_thinking": False}}
    req = urllib.request.Request(f"http://127.0.0.1:{PORT}/v1/chat/completions", json.dumps(body).encode(),
                                 {"Content-Type": "application/json"})
    try:
        with urllib.request.urlopen(req, timeout=900) as r:
            txt = json.load(r)["choices"][0]["message"]["content"]
        arr = json.loads(re.search(r"\[.*\]", txt, re.S).group(0))
    except Exception as e:
        print("fail", job, e, flush=True)
        return []
    key = "|".join(job)
    return [{"job": key, "lang": lang, "variety": variety, "preset": preset.rstrip("2"), "text": s.strip()}
            for s in arr if isinstance(s, str) and 3 <= len(s.split()) <= 70]


def main():
    done = set()
    if OUT.exists():
        done = {json.loads(l)["job"] for l in OUT.read_text().splitlines() if l.strip()}
    todo = [j for j in jobs() if "|".join(j) not in done]
    print(f"{len(todo)} jobs to run ({len(done)} done)", flush=True)
    if not todo:
        return
    srv = subprocess.Popen(["systemd-run", "--user", "--scope", "-q", "-p", "MemoryMax=11G", "-p", "MemorySwapMax=0",
                            str(ROOT / "tools/llama/llama-server"), "-m", str(ROOT / "models/gemma-4-12b-it-qat-q4_0.gguf"),
                            "--port", str(PORT), "-fit", "on", "-c", "8192", "-np", "2", "--jinja"],
                           stdout=open(OUT.parent / "lite_sources.server.log", "w"), stderr=subprocess.STDOUT)
    try:
        for _ in range(300):
            if srv.poll() is not None:
                sys.exit("gemma server exited, see data/lite_sources.server.log")
            try:
                urllib.request.urlopen(f"http://127.0.0.1:{PORT}/health", timeout=2); break
            except Exception:
                time.sleep(2)
        else:
            sys.exit("gemma server never became ready")
        t0 = time.time(); n = 0
        with ThreadPoolExecutor(2) as ex, open(OUT, "a") as f:
            for i, rows in enumerate(ex.map(ask, todo), 1):
                for r in rows:
                    f.write(json.dumps(r, ensure_ascii=False) + "\n")
                f.flush(); n += len(rows)
                el = time.time() - t0
                print(f"{i}/{len(todo)} jobs, {n} sentences, {el/60:.0f} min, eta {el/i*(len(todo)-i)/60:.0f} min", flush=True)
    finally:
        srv.terminate(); srv.wait(timeout=30)
    total = sum(1 for l in OUT.read_text().splitlines() if l.strip())
    if total < 2000:
        sys.exit(f"only {total} source sentences: not enough to continue")


if __name__ == "__main__":
    main()
