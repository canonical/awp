# Evaluation Technical Report — toy

## 1. Executive summary

> This is a CC-EAL7-ready assessment, not a certification.
> No certificate is granted or implied: a real certification requires a
> certification body working with a licensed evaluation facility.

## 2. Identification

## 3. TOE description and boundary

## 4. Evaluation evidence inventory

## 5. Results by class

### 5.1 ASE

### 5.2 ADV

The depth of the model, pasted from `bin/cc-lint.sh --depth toy-analysis`:

```depth
depth: legacy (no repository)
excluded: 0 names (-)
INFO C-D7 grades: thm 1 def 1 assumed 1 (3 names)
DEBT C-D5 legacy
judged: legacy (depth not measured)
```

### 5.3 AGD

### 5.4 ALC

### 5.5 ATE

### 5.6 AVA

## 6. Verdict summary table

| Component | Verdict | Annotation |
|---|---|---|
| ASE_INT.1 | PASS | - |
| ASE_SPD.1 | INCONCLUSIVE | absent evidence |
| ASE_ECD.1 | INCONCLUSIVE | - |
| ASE_CCL.1 | INCONCLUSIVE | capped by ASE_ECD.1 ASE_REQ.2 |
| ASE_OBJ.2 | INCONCLUSIVE | capped by H2 R-CLEANROOM ASE_SPD.1 |
| ASE_REQ.2 | INCONCLUSIVE | capped by H2 R-CLEANROOM ASE_OBJ.2 ASE_ECD.1 |
| ASE_TSS.1 | INCONCLUSIVE | capped by ASE_REQ.2 ADV_FSP.6 |
| ADV_ARC.1 | FAIL | - |
| ADV_FSP.6 | INCONCLUSIVE | capped by ADV_TDS.6 ADV_IMP.2 |
| ADV_IMP.2 | INCONCLUSIVE | capped by ADV_TDS.6 ALC_TAT.3 ALC_CMC.5 |
| ADV_INT.3 | INCONCLUSIVE | capped by ADV_IMP.2 ADV_TDS.6 ALC_TAT.3 |
| ADV_SPM.1 | INCONCLUSIVE | capped by H2 H3.1 R-CLEANROOM ASE_OBJ.2 ASE_REQ.2 ADV_FSP.6 |
| ADV_TDS.6 | INCONCLUSIVE | capped by R-DEPTH ADV_FSP.6 |
| AGD_OPE.1 | INCONCLUSIVE | capped by ADV_FSP.6 |
| AGD_PRE.1 | INCONCLUSIVE | - |
| ALC_CMC.5 | INCONCLUSIVE | capped by ALC_CMS.5 ALC_DVS.2 ALC_LCD.2 |
| ALC_CMS.5 | INCONCLUSIVE | - |
| ALC_DEL.1 | INCONCLUSIVE | candidate exemption |
| ALC_DVS.2 | INCONCLUSIVE | capped by R-SITE |
| ALC_LCD.2 | INCONCLUSIVE | - |
| ALC_TAT.3 | INCONCLUSIVE | capped by ADV_IMP.2 |
| ATE_COV.3 | INCONCLUSIVE | capped by ADV_FSP.6 ATE_FUN.2 |
| ATE_DPT.4 | INCONCLUSIVE | capped by ADV_ARC.1 ADV_TDS.6 ADV_IMP.2 ATE_FUN.2 |
| ATE_FUN.2 | INCONCLUSIVE | capped by ATE_COV.3 |
| ATE_IND.3 | INCONCLUSIVE | capped by ADV_FSP.6 AGD_OPE.1 AGD_PRE.1 ATE_COV.3 ATE_FUN.2 |
| AVA_VAN.5 | INCONCLUSIVE | capped by ADV_ARC.1 ADV_FSP.6 ADV_TDS.6 ADV_IMP.2 AGD_OPE.1 AGD_PRE.1 ATE_DPT.4 |
Components (26): 1 PASS · 1 FAIL · 24 INCONCLUSIVE.
Overall verdict: FAIL

## 7. Observations and recommendations

## Annex A. Attack potential calculations

## Annex B. Traceability

See `traceability-matrix.tsv`.

## Sign-off status

Unsigned.
