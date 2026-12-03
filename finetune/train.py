#!/usr/bin/env python3
"""QLoRA fine-tune of Hy-MT3-7B on data/train.jsonl (fits a 6 GB GPU).
Loss only on the assistant (translation) tokens. Output: out/lora/ (PEFT adapter)."""
import json, math, os, sys, time
from pathlib import Path
import torch
from transformers import AutoModelForCausalLM, AutoTokenizer, BitsAndBytesConfig
import bitsandbytes as bnb
from peft import LoraConfig, get_peft_model

os.environ.setdefault("PYTORCH_CUDA_ALLOC_CONF", "expandable_segments:True")
HERE = Path(__file__).parent
BASE, OUT = HERE / "base", HERE / "out/lora"
MAXLEN, ACCUM, EPOCHS = 256, 16, 1
LR = float(os.environ.get("LR", "1e-4"))
LIMIT = int(sys.argv[1]) if len(sys.argv) > 1 else None  # quick smoke test: train.py 40

tok = AutoTokenizer.from_pretrained(BASE)
model = AutoModelForCausalLM.from_pretrained(
    BASE, device_map={"": 0}, dtype=torch.bfloat16, low_cpu_mem_usage=True,
    quantization_config=BitsAndBytesConfig(load_in_4bit=True, bnb_4bit_quant_type="nf4",
                                           bnb_4bit_use_double_quant=True, bnb_4bit_compute_dtype=torch.bfloat16))
# (prepare_model_for_kbit_training would upcast the 1 GB embedding to fp32 → OOM on 6 GB)
model.config.use_cache = False
model.gradient_checkpointing_enable(gradient_checkpointing_kwargs={"use_reentrant": False})
model.enable_input_require_grads()
if (OUT / "adapter_config.json").exists():  # resume from last checkpoint
    from peft import PeftModel
    model = PeftModel.from_pretrained(model, OUT, is_trainable=True)
    DONE = json.loads((OUT / "progress.json").read_text())["step"]
    print("resuming from step", DONE)
else:
    DONE = 0
    model = get_peft_model(model, LoraConfig(r=16, lora_alpha=32, lora_dropout=0.05, task_type="CAUSAL_LM",
                                         target_modules=["q_proj", "k_proj", "v_proj", "o_proj",
                                                         "gate_proj", "up_proj", "down_proj"]))

model.print_trainable_parameters()
print(f"VRAM after load: {torch.cuda.memory_allocated()/2**30:.2f} GiB", flush=True)


def encode(e):
    prompt = tok.apply_chat_template(e["messages"][:-1], tokenize=False, add_generation_prompt=True)
    full = tok.apply_chat_template(e["messages"], tokenize=False)
    assert full.startswith(prompt), "chat template prefix mismatch"
    p = tok(prompt, add_special_tokens=False)["input_ids"]
    ids = tok(full, add_special_tokens=False)["input_ids"][:MAXLEN]
    labels = [-100] * min(len(p), len(ids)) + ids[len(p):]
    return ids, labels


data = [json.loads(l) for l in (HERE / "data/train.jsonl").read_text(encoding="utf-8").splitlines()][:LIMIT]
enc = [x for x in map(encode, data) if any(l != -100 for l in x[1])]
steps = math.ceil(len(enc) * EPOCHS / ACCUM)
opt = bnb.optim.PagedAdamW8bit([p for p in model.parameters() if p.requires_grad], lr=LR, weight_decay=0.0)
sched = torch.optim.lr_scheduler.LambdaLR(
    opt, lambda s: min(1.0, (s + 1) / 30) * max(0.05, 0.5 * (1 + math.cos(math.pi * s / steps))))
def save(step):
    model.save_pretrained(OUT)
    (OUT / "progress.json").write_text(json.dumps({"step": step, "steps": steps}))


model.train(); t0 = time.time(); run = 0.0; step = DONE
for _ in range(DONE):
    sched.step()
for epoch in range(EPOCHS):
    for i, (ids, labels) in enumerate(enc, 1):
        if i <= DONE * ACCUM:
            continue
        # Only the translation tokens need logits: saves ~1 GB vs. full-sequence logits.
        n = sum(l != -100 for l in labels)
        x = torch.tensor([ids], device=0)
        logits = model(input_ids=x, logits_to_keep=n + 1).logits[0, :-1].float()
        loss = torch.nn.functional.cross_entropy(logits, torch.tensor(ids[-n:], device=0)) / ACCUM
        loss.backward(); run += loss.item()
        if i % ACCUM == 0 or i == len(enc):
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            opt.step(); sched.step(); opt.zero_grad(set_to_none=True); step += 1
            if step % 10 == 0 or step == steps:
                el = time.time() - t0
                print(f"step {step}/{steps} loss {run/ (10 if step % 10 == 0 else (step % 10)):.4f} "
                      f"lr {sched.get_last_lr()[0]:.2e} vram {torch.cuda.max_memory_allocated()/2**30:.2f}G "
                      f"elapsed {el/60:.1f}m eta {el/max(1,step-DONE)*(steps-step)/60:.1f}m", flush=True)
                run = 0.0
            if step % 50 == 0:
                save(step)
save(step)
print("saved", OUT)
