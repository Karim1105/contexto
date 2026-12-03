#!/usr/bin/env bash
# Upload the Egyptian adapter to Hugging Face and point the app's catalog at it.
# Usage: tools/upload_hf.sh <hf-username>/<repo-name>      e.g. tools/upload_hf.sh myname/contexto-models
# The first run asks for a token (create one at https://huggingface.co/settings/tokens, type "Write").
# Paste it only into this terminal prompt; it is stored by the hf CLI in ~/.cache/huggingface.
set -euo pipefail
REPO="${1:?usage: $0 <user>/<repo>}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
HF="$ROOT/finetune/.venv/bin/hf"
FILE="$ROOT/finetune/out/egypt-lora-v2.gguf"
SHA=fc903bc11591b48d5c69c66372d82d4182b3032b0dadb78a800cdaf20db3f210

echo "$SHA  $FILE" | sha256sum -c -
"$HF" auth whoami >/dev/null 2>&1 || "$HF" auth login
"$HF" repos create "$REPO" --type model --exist-ok
"$HF" upload "$REPO" "$FILE" egypt-lora.gguf --commit-message "Egyptian Arabic LoRA for Hy-MT3-7B (v2)"

URL="https://huggingface.co/$REPO/resolve/main/egypt-lora.gguf"
python3 - "$ROOT/app/lib/engine/model_manager.dart" "$URL" <<'EOF'
import sys, re
p, url = sys.argv[1], sys.argv[2]
s = open(p, encoding="utf-8").read()
s2 = re.sub(r"(Import file\".\n\s*)'[^']*'(, 83917120)", lambda m: f"{m.group(1)}'{url}'{m.group(2)}", s)
assert s2 != s, "catalog entry not found"
open(p, "w", encoding="utf-8").write(s2)
EOF
echo "Checking the public download..."
curl -sIL "$URL" | grep -iE "^HTTP|content-length" | tail -2
echo "Done. Catalog now points at $URL — rebuild the app."
