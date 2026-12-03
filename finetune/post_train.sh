#!/usr/bin/env bash
# After training: LoRA → GGUF adapter, held-out eval, 36-case bench comparison.
set -euo pipefail
cd "$(dirname "$0")"
PYTHONPATH=~/development/llama.cpp/gguf-py .venv/bin/python ~/development/llama.cpp/convert_lora_to_gguf.py \
  out/lora --base base --outtype f16 --outfile out/lora.gguf
# wait until the training process has released its VRAM (eval OOMed once otherwise)
for _ in $(seq 60); do [ "$(nvidia-smi --query-gpu=memory.used --format=csv,noheader,nounits | head -1)" -lt 1500 ] && break; sleep 5; done
.venv/bin/python eval.py ft ../models/Hy-MT3-7B-Q4_K_M.gguf out/lora.gguf
cp ../bench/results/hymt3-7b.json ../bench/results/hymt3-7b.before.json
python3 ../bench/run_bench.py hymt3-7b hymt3-7b-ft
