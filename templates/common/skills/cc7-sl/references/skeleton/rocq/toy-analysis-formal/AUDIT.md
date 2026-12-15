# Audit of the model

outline-sha256: c4332e6850639e0f752e527199b17f31018d8fa509e53bb321978b3b52a1d2f0
architecture-sha256: f1cd24efe0ebc961836b3b76d8e7ade28dc156803b0618f0241bbf3e5f30c297
model-sha256: c9db1dead58b23dea5994deadcc5a0c8de2099aa634b422d5fe9e6db2c129384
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
