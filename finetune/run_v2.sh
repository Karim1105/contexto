#!/usr/bin/env bash
# v2: replay data → rebuild mix → train (LR 7e-5) → convert → eval → bench
set -euo pipefail
cd "$(dirname "$0")"
[ -f data/replay.jsonl ] || python3 replay.py
python3 build.py
LR=7e-5 ./run_train.sh
grep -q '"step": ' out/lora/progress.json
./post_train.sh
