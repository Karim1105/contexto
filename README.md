<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/banner-dark.png">
    <img src="docs/banner-light.png" width="520" alt="Contexto">
  </picture>
</p>

An offline translator between **English**, **Arabic** (Modern Standard and Egyptian) and **Spanish** (Spain and
Latin America) that follows tone and context. It translates by meaning rather than word for word, and runs
entirely on your own computer or phone: Windows, Linux and Android.

<p align="center">
  <img src="docs/screenshots/light-1-translate.png" width="820" alt="Egyptian Arabic to Spanish, with the idiom explained">
</p>

## Download
Get the latest build from **[Releases](https://github.com/Karim1105/contexto/releases/latest)**:

| Platform | File | Notes |
|---|---|---|
| Windows 10/11 (64-bit) | `Contexto-Setup.exe` | The installer is not code-signed, so SmartScreen may ask you to confirm ("More info" → "Run anyway") |
| Linux (x86-64) | `Contexto-linux-x64.tar.gz` | Extract and run `Contexto/contexto`. Needs GTK 3; a Vulkan driver lets it use the graphics card |
| Android 9+ (arm64) | `Contexto-android-arm64.apk` | Allow installs from this source when asked. Uninstall an older build first if Android refuses to update it |

On first launch the app checks your hardware and recommends which translation models to download (1.9 GB to
7 GB, resumable, checked with SHA-256). On a machine with no internet, copy the model files over and use
**Settings → Models → Import file**.

| Model | Size | Runs well on |
|---|---|---|
| Fast (1.8B) | 1.9 GB | Any laptop with 8 GB of memory, most phones |
| Best (7B) | 5.1 GB | A graphics card with 6 GB (about 1 s a sentence), a 4 GB card such as a laptop RTX 3050 (part of the model on the card, about 3 s), 16 GB of memory on the processor alone (about 9 s), or a flagship phone (12 GB) |
| Egyptian Arabic add-on | 84 MB | Used with the Best model whenever Egyptian Arabic is involved |

Our fine-tuned models are on Hugging Face: **[Tigeroats/contexto-models](https://huggingface.co/Tigeroats/contexto-models)**.

## Screenshots

**Desktop**

| | |
|---|---|
| <img src="docs/screenshots/light-2-context.png" alt="Context note"> | <img src="docs/screenshots/light-3-draft.png" alt="Live draft"> |
| A context note turns *table* into *tabla* (a spreadsheet) instead of *mesa* | The Fast model drafts while you type; the Best model then replaces the draft |
| <img src="docs/screenshots/light-6-dictionary.png" alt="Dictionary"> | <img src="docs/screenshots/light-7-dictionary-ar.png" alt="Arabic dictionary"> |
| Dictionary with real example sentences | Arabic → Spanish lookups |
| <img src="docs/screenshots/light-8-history.png" alt="History"> | <img src="docs/screenshots/light-9-settings.png" alt="Settings"> |
| History of past translations | Models, hardware check and offline import |
| <img src="docs/screenshots/light-0-setup.png" alt="First run"> | <img src="docs/screenshots/light-4-empty.png" alt="Empty state"> |
| First run: recommends models for this hardware | Starting point with example sentences |

**Dark theme**

| | |
|---|---|
| <img src="docs/screenshots/dark-1-translate.png" alt="Translate, dark"> | <img src="docs/screenshots/dark-6-dictionary.png" alt="Dictionary, dark"> |
| <img src="docs/screenshots/dark-2-context.png" alt="Context, dark"> | <img src="docs/screenshots/dark-8-history.png" alt="History, dark"> |

**Phone**

| | | | |
|---|---|---|---|
| <img src="docs/screenshots/phone-1-translate.png" alt="Translate on a phone"> | <img src="docs/screenshots/phone-2-context.png" alt="Context on a phone"> | <img src="docs/screenshots/phone-6-dictionary.png" alt="Dictionary on a phone"> | <img src="docs/screenshots/phone-8-history.png" alt="History on a phone"> |
| Translate | Context note | Dictionary | History |

**Tablet**

| | |
|---|---|
| <img src="docs/screenshots/mid-1-translate.png" alt="Translate on a tablet"> | <img src="docs/screenshots/mid-6-dictionary.png" alt="Dictionary on a tablet"> |

## Features
- **Tone presets:** General, Friendly, Formal, Political, Business, Academic, Legal, Medical, Technical
- **Context note:** "a waiter talking to a customer" turns *table* into *mesa*; "a data analyst's report" turns it into *tabla*
- **Regional varieties:** Spain or Latin American Spanish, Modern Standard or Egyptian Arabic, in both directions
- **Two engines:** the Fast model drafts while you type, then the Best model replaces the draft
- **Idioms and slang:** known expressions are passed to the model as hints (*دمه خفيف* → *es muy gracioso*, not "light blood"; *estoy hecho polvo* → "I'm exhausted")
- **Offline dictionary:** 345k entries from Wiktionary, plus 170k real sentence pairs from Tatoeba
- **History** of past translations, light and dark themes, layouts for desktop, tablet and phone
- **Optional online boost:** with a free Google Gemini key; falls back to the offline models when it fails

## How it works
Every request goes through the same pipeline, in pure Dart: the text is split into sentences (with the previous
ones kept as context), matched against the idiom table, and turned into a prompt in Hy-MT3's own format with the
chosen tone, variety and context note. The prompt wording depends on the direction: Spanish source text gets
extra instructions about dropped subject pronouns and keeping the tone. The model runs through llama.cpp
(via `llamadart`, bundled into the app). If an answer comes back in the wrong language or echoes the prompt, it
is retried with a minimal prompt. Results are cached in SQLite.

The Egyptian add-on and the Fast model are our own fine-tunes; see the sections below.

## Design
The identity comes from Al-Andalus, where Arabic and Spanish lived side by side for centuries: lapis blue and
saffron on warm paper, with a horseshoe-arch logo. The interface itself is deliberately quiet:
- **Type:** hierarchy comes from type and spacing rather than boxes. IBM Plex Sans Arabic covers Latin and Arabic in one family, and Instrument Serif (Amiri for Arabic) is kept for the wordmark and dictionary headwords, as in a printed dictionary.
- **Colour:** each colour has one job. Lapis marks the translation, saffron marks focus and highlights, and everything else is neutral.
- **Layouts:** a sidebar on desktop, a compact rail on tablets, bottom navigation on phones. Every screen in both themes and all three sizes is in [`docs/screenshots/`](docs/screenshots).

## Repository layout
| Path | What |
|---|---|
| `app/` | The Flutter app (Windows, Android, Linux) |
| `app/assets/prompt_spec.json` | Prompt wording and presets, shared by the app, the benchmarks and the training scripts |
| `app/assets/idioms.json` | Idiom and slang hints |
| `bench/` | Model comparison: 36 hard test cases, runner, results |
| `bench/reverse/` | Spanish → English/Arabic test set, harness and before/after report |
| `finetune/` | Egyptian fine-tune: prep, pivot, replay, train (QLoRA on a 6 GB GPU), eval, export |
| `finetune/lite/` | Distils the 7B into the Fast 1.8B model (`run_lite.sh`, end to end) |
| `tools/build_dict.py` | Builds the dictionary (`app/assets/dict.sqlite`) from Wiktionary and Tatoeba |
| `tools/upload_hf.sh` | Publishes the fine-tuned models to Hugging Face and fills in the app's download links |
| `.github/workflows/build.yml` | Builds the Windows installer, Linux app and APK; a `v*` tag publishes a release |

## Building from source
Requirements: Flutter 3.50+, plus JDK 17 and the Android SDK for the APK.
```bash
cd app
flutter build linux --release                                   # Linux
flutter build apk --release --target-platform android-arm64     # Android
flutter build windows --release                                 # Windows (on Windows)
```
On Windows, then compile `app/windows/installer.iss` with Inno Setup 6 to get `Contexto-Setup.exe`.
GitHub Actions does all three on every push to `main` (download them from the run's Artifacts).
On a slow connection, pre-download the llamadart native bundle into
`~/.pub-cache/hosted/pub.dev/llamadart-<ver>/.dart_tool/llamadart/native_bundles_v2/<tag>/<platform>/`
(the build hook gives up after 10 minutes).

Tests: `flutter test`. The tests that need a model run when `MODEL` (and `ADAPTER`) point at GGUF files.
`SHOTS=<dir> flutter test test/screens_test.dart` renders every page to PNG without a window, and
`ICONS=<dir> flutter test test/icon_test.dart` renders the app icon and the banner above.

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
