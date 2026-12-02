#!/usr/bin/env bash
# Full fine-tune; safe to re-run after an interruption (resumes from out/lora).
cd "$(dirname "$0")"
systemd-run --user --scope -q -p MemoryMax=12G -p MemorySwapMax=2G .venv/bin/python train.py 2>&1 \
  | grep --line-buffered -vE "Loading weights|Fetching|rope_parameters|kernels" >> out/train.log
