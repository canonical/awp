# Audit of the model

outline-sha256: c4332e6850639e0f752e527199b17f31018d8fa509e53bb321978b3b52a1d2f0
architecture-sha256: f1cd24efe0ebc961836b3b76d8e7ade28dc156803b0618f0241bbf3e5f30c297
model-sha256: 8108cca7c056b2a7cac5189ab3767230c521d63842e138efcf17b710e362d091
actors: model-author-1 model-auditor-1
barrier: UNVERIFIED
prompts: TEMPLATE
sandbox: yes
records: clean
changed-modules: -

Auditor: PASS
- `bin/cc-model-check.sh model` passes: the build from the sources, `Print Assumptions ToyModel.Checksum.accept_sound` and `rocqchk` show only `ToyModel.Checksum.crcOracle`, the idealization I1.
- coverage: three outline functions, three contracts; six sections, one module.
- I1 has one home line and a non-vacuity theorem, `crcOracle_inhabited`.
