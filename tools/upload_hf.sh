#!/usr/bin/env bash
# Upload our two fine-tunes to Hugging Face and point the app's catalog at them:
#   egypt-lora.gguf                   Egyptian Arabic LoRA for the 7B (84 MB)
#   Hy-MT3-1.8B-contexto-Q8_0.gguf    distilled Fast model (1.9 GB)
#   Hy-MT3-7B-Q4_K_M.gguf             unchanged copy of Tencent's 7B (5.1 GB), so every download comes from one place
# Usage: tools/upload_hf.sh <hf-username>/<repo-name>      e.g. tools/upload_hf.sh myname/contexto-models
# The first run asks for a token (create one at https://huggingface.co/settings/tokens, type "Write").
# Paste it only into this terminal prompt; it is stored by the hf CLI in ~/.cache/huggingface.
set -euo pipefail
REPO="${1:?usage: $0 <user>/<repo>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HF="$ROOT/finetune/.venv/bin/hf"
# local file | name on the hub | sha256 | bytes (as in app/lib/engine/model_manager.dart) | commit message
FILES=(
  "finetune/out/egypt-lora-v2.gguf|egypt-lora.gguf|fc903bc11591b48d5c69c66372d82d4182b3032b0dadb78a800cdaf20db3f210|83917120|Egyptian Arabic LoRA for Hy-MT3-7B (v2)"
  "finetune/out/Hy-MT3-1.8B-contexto-Q8_0.gguf|Hy-MT3-1.8B-contexto-Q8_0.gguf|8a50d77cf799cf75586782576566b998902e3ae7ca194972ba721cdeafa9ce88|1908528352|Hy-MT3-1.8B distilled from the 7B (Contexto prompts), Q8_0"
  "models/Hy-MT3-7B-Q4_K_M.gguf|Hy-MT3-7B-Q4_K_M.gguf|e08a5098918c6615e1a84fbe714637237bfdc832e17761bdde4bb65878eb17c9|5145531232|Hy-MT3-7B Q4_K_M (unchanged copy of tencent/Hy-MT3-7B-GGUF)"
)

for row in "${FILES[@]}"; do
  IFS='|' read -r file _ sha _ _ <<<"$row"
  echo "$sha  $ROOT/$file" | sha256sum -c -
done
"$HF" auth whoami >/dev/null 2>&1 || "$HF" auth login
"$HF" repos create "$REPO" --type model --exist-ok
"$HF" upload "$REPO" "$ROOT/tools/hf_model_card.md" README.md --commit-message "Model card"

for row in "${FILES[@]}"; do
  IFS='|' read -r file name _ bytes msg <<<"$row"
  "$HF" upload "$REPO" "$ROOT/$file" "$name" --commit-message "$msg"
  URL="https://huggingface.co/$REPO/resolve/main/$name"
  python3 - "$ROOT/app/lib/engine/model_manager.dart" "$URL" "$bytes" <<'EOF'
import sys, re
p, url, size = sys.argv[1:]
s = open(p, encoding="utf-8").read()
s2, n = re.subn(r"'[^']*'(,\s*%s,)" % size, lambda m: f"'{url}'{m.group(1)}", s, count=1)
assert n == 1 and f"'{url}'" in s2, f"catalog entry with size {size} not found"
open(p, "w", encoding="utf-8").write(s2)
EOF
  echo "Checking the public download of $name..."
  curl -sIL "$URL" | grep -iE "^HTTP|content-length" | tail -2
done
echo "Done. The catalog now points at huggingface.co/$REPO. Rebuild the app."
