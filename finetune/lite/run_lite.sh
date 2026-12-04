#!/usr/bin/env bash
# 1.8B distillation, end to end and resumable:
# Gemma sources → 7B teacher → LoRA train → merge/Q8_0 → before/after eval.
set -euo pipefail
cd "$(dirname "$0")/.."
ROOT=$(cd .. && pwd)
python3 lite/gen_sources.py
python3 lite/teacher.py
python3 - <<'PY'
import json, collections
rows = [json.loads(l) for l in open("data/lite_train.jsonl")]
c = collections.Counter((r["dir"], r["ok"]) for r in rows)
print("teacher:", sorted(c.items()))
PY
systemd-run --user --scope -q -p MemoryMax=12G -p MemorySwapMax=2G .venv/bin/python lite/train_lite.py 2>&1 \
  | grep --line-buffered -vE "Loading weights|Fetching|rope_parameters|kernels" >> out/lite_train.log
grep -q '"step": ' out/lite_lora/progress.json
for _ in $(seq 60); do [ "$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1)" -lt 1500 ] && break; sleep 5; done
PYTHONPATH=~/development/llama.cpp/gguf-py .venv/bin/python lite/export_lite.py
# before/after on the reverse set + round trips (stock 1.8B vs distilled)
cd "$ROOT"
LITE=1 TAG=lite_ python3 bench/reverse/run.py final
LITE=1 LITE_MODEL="$ROOT/finetune/out/Hy-MT3-1.8B-contexto-Q8_0.gguf" TAG=liteft_ python3 bench/reverse/run.py final
echo LITE_PIPELINE_DONE
