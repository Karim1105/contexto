# Context-aware offline translator — EN / AR (MSA + Egyptian) ⇄ ES (Spain + LatAm)

## Architecture
```
Flutter app (Windows · Android · Linux for dev)
├── UI: source/target pickers, Spanish variant (ES/LatAm), Arabic variant (MSA/Egyptian),
│        preset chips, optional "context" box, alternatives, dictionary tab, history
├── Pipeline (pure Dart)
│   1. segment text into sentences, keep 1–2 neighbours as context
│   2. glossary pass: dictionary + idiom table hits → "translate X as Y" hints
│   3. prompt builder (Hy-MT personalization/background format)
│   4. engine: local llama.cpp (llamadart, bundled natively)  |  optional cloud (free Gemini key)
│   5. cache (sqlite) keyed by text+langs+preset+context
├── Dictionary: SQLite built from Wiktionary (kaikki.org extracts) EN/ES/AR + idiom table,
│               downloadable updates when online
└── Model manager: picks model by hardware (RAM/VRAM), first-run download with progress,
                   "import model file" for fully offline installs, checksum verification
```

## Engine tiers
| tier | model | target hardware |
|---|---|---|
| Lite | Hy-MT3-1.8B Q8 (~1.9 GB) | any 8 GB laptop (CPU ok), mid phones |
| Full | Hy-MT3-7B Q4_K_M (~5 GB) | GPU laptops / 16 GB RAM, flagship phones |
| Cloud | free Gemini API key (opt-in) | online only |
(Pending bake-off — see bench/.)

Hardware assessment on first run (RAM, free disk, GPU + VRAM via llama.cpp device report, Android total RAM)
→ recommends Lite, Lite+Full, or Lite+Cloud; user can override.
Dual-model mode: Lite (CPU) gives a live preview while typing; Full (GPU) refines on pause/Translate.
Manual Fast/Best toggle in settings.

## Phases
0. Bake-off: bench/run_bench.py over bench/testset.jsonl → pick engine + prompt. ← now
1. Flutter skeleton + llamadart engine + prompt pipeline, Linux desktop build.
2. Dictionary build script + dictionary UI; idiom/terminology table.
3. Model manager (download/import/tier detection), cache, history.
4. Android APK build + on-device test (Snapdragon 8s Gen 3).
5. Optional fine-tune (QLoRA on Hy-MT3-1.8B) if bake-off shows weak spots (likely Egyptian).
6. Windows build on a Windows machine + Inno Setup installer.
