# Audit of the model

outline-sha256: c4332e6850639e0f752e527199b17f31018d8fa509e53bb321978b3b52a1d2f0
architecture-sha256: f1cd24efe0ebc961836b3b76d8e7ade28dc156803b0618f0241bbf3e5f30c297
model-sha256: 2ace80a5017041c7f4a589ebb017eb1a5abc4231bee984ae802eaed09544468f
actors: model-author-1 model-auditor-1
barrier: UNVERIFIED
prompts: TEMPLATE
sandbox: yes
records: clean
changed-modules: -

Auditor: PASS
- `lake build` green, no `sorry`; `#print axioms Toy.accept_sound` shows only `propext`.
- coverage: three outline functions, three contracts; six sections, one module.
- I1 has one home line and a non-vacuity theorem.
