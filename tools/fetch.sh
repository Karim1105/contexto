#!/usr/bin/env bash
# Fetch llama.cpp (Vulkan build) and bake-off candidate models. Resumable.
set -euo pipefail
cd "$(dirname "$0")/.."
B=b12927
if [ ! -x tools/llama/llama-server ]; then
  curl -L --fail -o tools/llama.tgz "https://github.com/ggml-org/llama.cpp/releases/download/$B/llama-$B-bin-ubuntu-vulkan-x64.tar.gz"
  mkdir -p tools/llama && tar -xzf tools/llama.tgz -C tools/llama --strip-components=1 && rm tools/llama.tgz
fi
get(){ curl -L --fail -C - -o "models/$2" "https://huggingface.co/$1/resolve/main/$2"; }
get tencent/Hy-MT3-7B-GGUF Hy-MT3-7B-Q4_K_M.gguf
get tencent/Hy-MT3-1.8B-GGUF Hy-MT3-1.8B-Q8_0.gguf
get mradermacher/translategemma-4b-it-GGUF translategemma-4b-it.Q4_K_M.gguf
get google/gemma-4-12B-it-qat-q4_0-gguf gemma-4-12b-it-qat-q4_0.gguf
echo ALL_DONE
