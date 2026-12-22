# Contexto — offline, context-aware translator (EN / AR ⇄ ES)

Translates **English** and **Arabic (Modern Standard + Egyptian)** to and from **Spanish (Spain + Latin America)**
by meaning rather than word for word, fully offline on Windows, Android and Linux.

- **Presets:** General, Friendly, Formal, Political, Business, Academic, Legal, Medical, Technical
- **Context box:** "a waiter talking to a customer" turns *table* into *mesa*; "a data analyst's report" turns it into *tabla*
- **Two engines:** a fast 1.8B model drafts while you type, then the 7B model replaces the draft with the final translation
- **Idiom table:** known idioms are passed to the model as hints (*دمه خفيف* → *es muy gracioso*, not "light blood")
- **Offline dictionary:** 345k entries from Wiktionary, plus 170k real sentence pairs from Tatoeba ("In context")
- **Optional online boost:** with a free Google Gemini key; switches back to the offline models automatically when it fails
- **Egyptian fine-tune:** a LoRA adapter for the 7B model, applied only when Egyptian Arabic is involved

## Design
The identity comes from Al-Andalus, where Arabic and Spanish lived side by side for centuries: lapis blue and
saffron on warm paper, with a horseshoe-arch logo. The interface itself is deliberately quiet:
- **Type:** hierarchy comes from type and spacing rather than boxes. IBM Plex Sans Arabic covers Latin and Arabic in one family, and Instrument Serif (Amiri for Arabic) is kept for the wordmark and dictionary headwords, as in a printed dictionary.
- **Colour:** each colour has one job. Lapis marks the translation, saffron marks focus and highlights, and everything else is neutral.
- **Controls:** small, consistent radii (10 px for controls, 14 px for panes). Lists are separated by hairlines rather than being card stacks.
- **Copy:** plain and specific. Real example sentences instead of feature lists, and real numbers ("1.3 s, on this device").
- **Layouts:** light and dark themes; a sidebar on desktop, a compact rail on tablets, bottom navigation on phones.
- **Previews:** `SHOTS=<dir> flutter test test/screens_test.dart` renders every page to PNG without a window. `ICONS=<dir> flutter test test/icon_test.dart` renders the app icon.

## Repository layout
| Path | What |
|---|---|
| `app/` | Flutter app (Windows, Android, Linux). Engine is llama.cpp via `llamadart`, bundled into the app |
| `app/assets/prompt_spec.json` | Prompt wording and presets, shared by the app, the benchmark and the training scripts |
| `app/assets/idioms.json` | Idiom / terminology hints |
| `bench/` | Model comparison: 36 hard test cases (`testset.jsonl`), runner, reports |
| `finetune/` | Egyptian fine-tune pipeline: prep, pivot, replay, build, train (QLoRA, 6 GB GPU), eval, export |
| `finetune/lite/` | Distils the 7B into the Fast 1.8B model (`run_lite.sh`, end to end) |
| `bench/reverse/` | Spanish → English/Arabic test set, harness and before/after report |
| `tools/upload_hf.sh` | Uploads the Egyptian add-on and the distilled 1.8B to Hugging Face and fills in the app's download links |
| `.github/workflows/build.yml` | Builds the Windows installer and the Android APK on GitHub |
| `tools/build_dict.py` | Builds `app/assets/dict.sqlite` |

## Building
Requirements: Flutter 3.50+, plus JDK 17 and the Android SDK for the APK.
```bash
cd app
flutter build linux --release                                   # Linux
flutter build apk --release --target-platform android-arm64     # Android
flutter build windows --release                                 # Windows (run on Windows)
```
On Windows, then compile `app/windows/installer.iss` with Inno Setup 6 to get `Contexto-Setup.exe`.
Without a Windows machine: every push to `main` runs `.github/workflows/build.yml`, which builds
`Contexto-Setup.exe` and the APK; download them from the run's Artifacts (a `v*` tag also makes a release).
On a slow connection, pre-download the llamadart native bundle into
`~/.pub-cache/hosted/pub.dev/llamadart-<ver>/.dart_tool/llamadart/native_bundles_v2/<tag>/<platform>/`
(the build hook gives up after 10 minutes).

The models download from inside the app on first run (with a hardware check, resumable download and SHA-256
verification), or can be installed with **Import file** for machines that are always offline.

## Model choice (bench/, 36 hard cases + manual review)
| Model | Verdict |
|---|---|
| **Tencent Hy-MT3-7B** (Apache-2.0) | Best; built-in prompt formats for style and background context; ~1.2 s/sentence on an RTX 3060 |
| Hy-MT3-1.8B | ~5× faster, weaker on idioms and Egyptian: used as the live draft engine |
| TranslateGemma-4B | Rejected: answered in English when asked for Spanish from Arabic; no style control |

## Egyptian fine-tune (finetune/)
Data: ArzEn-MultiGenre (CC BY 4.0, human EGY↔EN) and MADAR (Cairo/MSA/EN; research licence; academic use).
Spanish targets come from translating the **human** English side with the base model (pivoting).
Results are in `finetune/out/eval_*.json` and `bench/results/`. v1 improved Egyptian scores on 500 held-out
sentences (EG→EN chrF++ 39.8→47.6, EG→ES 42.6→46.1, ES→EG 30.7→32.3) but forgot preset/context control.
v2 mixes in 5.5k replay examples (the base model's own outputs across all presets and contexts) to prevent that.

| Held-out chrF++ (500 sentences) | Base | v1 | **v2 (shipped)** |
|---|---|---|---|
| Egyptian → English | 39.8 | 47.6 | **46.6** |
| Egyptian → Spanish | 42.6 | 46.1 | **45.8** |
| Spanish → Egyptian | 30.7 | 32.3 | **31.6** |
| English → Spanish (drift from base) | — | large | small |

On the 36-case bench, v2 brings back everything v1 broke (formal *usted*, *tabla* vs *mesa* from context, no
*computer → car*, no tokenized punctuation). The app applies the adapter only to requests involving Egyptian;
all other directions use the untouched base model.

## Distilled Fast model (finetune/lite/)
The stock 1.8B sometimes answered in the wrong language, lost who did what in Spanish, or translated idioms
word for word. Gemma 4 12B wrote 3,655 natural source sentences (Spanish from nine regions, US/UK English, MSA,
ten registers); the 7B with the Egyptian adapter translated 12,255 requests using the app's own prompts; a LoRA
on the 1.8B learned from the 12,152 that passed the checks, merged and exported at the stock size (Q8_0).
On the Spanish → English/Arabic set it is better on about 30 of 118 outputs and worse on about 12
(`bench/reverse/report.md`). Until it is on Hugging Face the app downloads the stock 1.8B instead.

## Credits and licences
Hy-MT3 (Tencent, Apache-2.0) · llama.cpp (MIT) · llamadart (MIT) · Wiktionary via kaikki.org (CC BY-SA) ·
Tatoeba (CC BY 2.0 FR) · ArzEn-MultiGenre (CC BY 4.0) · MADAR corpus (research licence) ·
IBM Plex Sans Arabic, Instrument Serif, Amiri (SIL Open Font License).
