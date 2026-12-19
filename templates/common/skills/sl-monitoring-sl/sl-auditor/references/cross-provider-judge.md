# Reaching the cross-provider judge (Dimension 8)

Load this when Dimension 8 needs a disjoint, cross-provider attestor for the residual an internal
audit cannot self-certify (soft-vs-soft faithfulness, self-description accuracy). The routing rule
itself (cross-provider or human; capability and disjointness are different axes) stays in
`SKILL.md`, Dimension 8.

## The `~/.local-llm-machine-ip.txt` trick

The canonical disjoint attestor is a **local/LAN LLM host running a non-Anthropic model**
(an ollama server — e.g. a Qwen / Gemma / DeepSeek / Mistral model, genuinely
cross-provider from Claude). Its address lives in one line at
`~/.local-llm-machine-ip.txt` (the host IP; the ollama API is
`$(cat ~/.local-llm-machine-ip.txt):11434`). The shipped gates already reference it
(`no_ceiling_gate.py`'s `disjoint_attestation.judge = "ollama@$(cat ~/.local-llm-machine-ip.txt)"`).

**If the file is ABSENT, do NOT fall back to a
same-provider (Claude) self-judgment or to a too-weak local base model — that is the
self-certification failure the audit hunts. Instead, STOP and ask the user to create
the file** with their LLM host's IP (one line), and to name a *capable instruct*
model on it (`curl -s $IP:11434/api/tags` lists them; prefer a ≥20B instruct model,
never a `*-base` completion model).

## Procedure once the file exists

1. Pick the model.
2. Run the **known-contradiction / known-consistent calibration controls** and only trust the
   judge if it discriminates them.
3. POST each review claim to `http://$IP:11434/api/generate`
   (`{"model":..., "prompt":..., "stream":false}`) and record the verdict as **cross-provider
   (authoritative if the model is capable and passed calibration; non-authoritative otherwise)**.

A capable model that passes calibration upgrades the D8 residual from *PENDING-human* to
*cross-provider-attested* — but a *human* AO adjudication is still the gold standard for
R5/Authorize.
