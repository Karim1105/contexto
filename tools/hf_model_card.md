---
license: other
license_name: mixed
base_model:
  - tencent/Hy-MT3-7B
  - tencent/Hy-MT3-1.8B
language: [en, es, ar, arz]
tags: [translation, gguf, llama.cpp, lora]
---

# Contexto models

Fine-tunes used by **Contexto**, an offline, context-aware translator between English / Arabic (Modern
Standard and Egyptian) and Spanish (Spain and Latin America). The app downloads
these files itself and checks their SHA-256; they also run with llama.cpp.

| File | What | Size | SHA-256 |
|---|---|---|---|
| `egypt-lora.gguf` | LoRA adapter for Hy-MT3-7B, applied only when Egyptian Arabic is the source or target | 84 MB | `fc903bc11591b48d5c69c66372d82d4182b3032b0dadb78a800cdaf20db3f210` |
| `Hy-MT3-1.8B-contexto-Q8_0.gguf` | Hy-MT3-1.8B distilled from the 7B with the app's prompts, merged, Q8_0 | 1.9 GB | `8a50d77cf799cf75586782576566b998902e3ae7ca194972ba721cdeafa9ce88` |
| `Hy-MT3-7B-Q4_K_M.gguf` | Unchanged copy of `tencent/Hy-MT3-7B-GGUF` (Q4_K_M), kept here so the app downloads everything from one place | 5.1 GB | `e08a5098918c6615e1a84fbe714637237bfdc832e17761bdde4bb65878eb17c9` |

## Egyptian adapter
Trained with QLoRA on human Egyptian ↔ English pairs from ArzEn-MultiGenre and MADAR (Cairo), with Spanish
obtained by translating the human English side, plus 5.5k "replay" examples of the base model's own output so
presets and context instructions keep working. Held-out chrF++ (500 sentences): Egyptian → English 39.8 → 46.6,
Egyptian → Spanish 42.6 → 45.8, Spanish → Egyptian 30.7 → 31.6.

```
llama-server -m Hy-MT3-7B-Q4_K_M.gguf --lora egypt-lora.gguf
```

## Distilled 1.8B
Gemma 4 12B wrote 3,655 natural source sentences (Spanish from nine regions, US/UK English, MSA, ten registers).
Hy-MT3-7B with the Egyptian adapter translated 12,255 requests; the 12,152 that passed output checks trained a
LoRA (r=32) on the bf16 1.8B for one epoch. Against the stock 1.8B on a 118-output Spanish → English/Arabic set
it is better on about 30 and worse on about 12. It is still clearly weaker than the 7B.

## Licences
Base models: Tencent Hy-MT3 (Apache-2.0). Training data: ArzEn-MultiGenre (CC BY 4.0) and the MADAR corpus,
whose licence permits research use only, so the Egyptian adapter is for research and academic use.
