#!/usr/bin/env bash
# Training env + base weights (resumable). Run from finetune/.
set -euo pipefail
cd "$(dirname "$0")"
[ -d .venv ] || uv venv -q --python 3.12 .venv
uv pip install -q --python .venv/bin/python torch --index-url https://download.pytorch.org/whl/cu128
uv pip install -q --python .venv/bin/python "transformers>=4.57" peft bitsandbytes accelerate datasets sacrebleu pandas pyarrow safetensors sentencepiece gguf
mkdir -p base
for f in config.json generation_config.json tokenizer.json tokenizer_config.json special_tokens_map.json chat_template.jinja model.safetensors.index.json model-0000{1,2,3,4}-of-00004.safetensors; do
  curl -sSL --fail --retry 10 --retry-all-errors -C - -o "base/$f" "https://huggingface.co/tencent/Hy-MT3-7B/resolve/main/$f"
done
mkdir -p base-1.8b  # for lite/ (distilling the Fast model)
for f in config.json generation_config.json tokenizer.json tokenizer_config.json special_tokens_map.json chat_template.jinja model.safetensors; do
  curl -sSL --fail --retry 10 --retry-all-errors -C - -o "base-1.8b/$f" "https://huggingface.co/tencent/Hy-MT3-1.8B/resolve/main/$f"
done
.venv/bin/python -c "import torch,transformers,peft,bitsandbytes;print('OK',torch.__version__,torch.cuda.is_available(),transformers.__version__)"
