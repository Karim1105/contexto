#!/usr/bin/env bash
# Download dictionary sources (resumable).
set -euo pipefail
mkdir -p "$(dirname "$0")/dictsrc" && cd "$(dirname "$0")/dictsrc"
get(){ curl -sSL --fail --retry 20 --retry-all-errors -C - -A "Mozilla/5.0 (dict-builder)" -o "$2" "$1"; }
T=https://downloads.tatoeba.org/exports/per_language
for f in ara/ara_sentences.tsv.bz2 spa/spa_sentences.tsv.bz2 eng/eng_sentences.tsv.bz2 \
         ara/ara-spa_links.tsv.bz2 ara/ara-eng_links.tsv.bz2 spa/spa-eng_links.tsv.bz2; do
  get "$T/$f" "$(basename "$f")"
done
get "https://kaikki.org/dictionary/Egyptian%20Arabic/kaikki.org-dictionary-EgyptianArabic.jsonl" egyptian.jsonl
get https://kaikki.org/dictionary/Arabic/kaikki.org-dictionary-Arabic.jsonl arabic.jsonl
get https://kaikki.org/dictionary/Spanish/kaikki.org-dictionary-Spanish.jsonl spanish.jsonl
ls -la
