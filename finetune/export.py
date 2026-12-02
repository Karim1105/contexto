#!/usr/bin/env python3
"""Merge the LoRA adapter into the base weights shard-by-shard (low RAM), then
convert to GGUF and quantize to Q4_K_M for the app.
Usage: .venv/bin/python export.py   → out/Hy-MT3-7B-eg-Q4_K_M.gguf"""
import json, shutil, subprocess, sys
from pathlib import Path
import torch
from safetensors.torch import load_file, save_file

HERE = Path(__file__).resolve().parent
BASE, LORA, MERGED = HERE / "base", HERE / "out/lora", HERE / "out/merged"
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
    if f.suffix != ".safetensors" and f.is_file():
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

f16 = HERE / "out/merged-f16.gguf"
out = HERE / "out/Hy-MT3-7B-eg-Q4_K_M.gguf"
subprocess.run([sys.executable, str(LLAMA / "convert_hf_to_gguf.py"), str(MERGED), "--outtype", "f16",
                "--outfile", str(f16)], check=True)
subprocess.run([str(QUANT), str(f16), str(out), "Q4_K_M"], check=True)
f16.unlink()
shutil.rmtree(MERGED)
print("wrote", out, f"{out.stat().st_size/1e9:.2f} GB")
