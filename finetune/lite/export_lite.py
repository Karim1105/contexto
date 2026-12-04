#!/usr/bin/env python3
"""Merge the distilled LoRA into the 1.8B base weights, then convert to a Q8_0 GGUF
(same size and format as the stock 1.8B the app ships with).
Usage: .venv/bin/python lite/export_lite.py   → out/Hy-MT3-1.8B-contexto-Q8_0.gguf"""
import json, shutil, subprocess, sys
from pathlib import Path
import torch
from safetensors.torch import load_file, save_file

HERE = Path(__file__).resolve().parent.parent
BASE, LORA, MERGED = HERE / "base-1.8b", HERE / "out/lite_lora", HERE / "out/lite_merged"
LLAMA = Path.home() / "development/llama.cpp"
QUANT = HERE.parent / "tools/llama/llama-quantize"

cfg = json.loads((LORA / "adapter_config.json").read_text())
scale = cfg["lora_alpha"] / cfg["r"]
lora = load_file(LORA / "adapter_model.safetensors")
# PEFT keys: base_model.model.<module>.lora_A.weight  →  base key <module>.weight
pairs = {}
for k, v in lora.items():
    mod = k.removeprefix("base_model.model.").replace(".lora_A.weight", "").replace(".lora_B.weight", "")
    pairs.setdefault(mod, {})["A" if ".lora_A." in k else "B"] = v
print(f"{len(pairs)} LoRA modules, scale {scale}")

MERGED.mkdir(parents=True, exist_ok=True)
for f in BASE.iterdir():
    if f.suffix not in (".safetensors", ".log") and f.is_file():
        shutil.copy(f, MERGED / f.name)
done = 0
for shard in sorted(BASE.glob("*.safetensors")):
    t = load_file(shard)
    for key in list(t):
        mod = key.removesuffix(".weight")
        if mod in pairs:
            a, b = pairs[mod]["A"].float(), pairs[mod]["B"].float()
            t[key] = (t[key].float() + scale * (b @ a)).to(t[key].dtype)
            done += 1
    save_file(t, MERGED / shard.name, metadata={"format": "pt"})
    print("merged", shard.name, flush=True)
    del t
assert done == len(pairs), f"only merged {done}/{len(pairs)} modules"

out = HERE / "out/Hy-MT3-1.8B-contexto-Q8_0.gguf"
subprocess.run([sys.executable, str(LLAMA / "convert_hf_to_gguf.py"), str(MERGED), "--outtype", "q8_0",
                "--outfile", str(out)], check=True)
shutil.rmtree(MERGED)
# the HunYuan converter overwrites eos with id 3 ("$"), so generation never stops; restore the real one
eos = json.loads((BASE / "config.json").read_text())["eos_token_id"]
subprocess.run([sys.executable, str(LLAMA / "gguf-py/gguf/scripts/gguf_set_metadata.py"), str(out),
                "tokenizer.ggml.eos_token_id", str(eos), "--force"], check=True)
print("wrote", out, f"{out.stat().st_size/1e9:.2f} GB")
