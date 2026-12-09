# The EAL7 package (CC:2022)

CC:2022 Part 5, Table 8 is the authority for the composition of EAL7; this file
restates it for loading and adds the dependency map, the deliverables checklist and
the pointers to the attack-potential annex of the CEM. When a report cites the
package, it cites Part 5 Table 8 (`cc-specs/text/CC2022-P5.txt`, search `Table 8`).
Part 5 also notes that EAL7 is practically limited to TOEs with tightly focused
security functionality that lends itself to formal analysis: this grounds the
advice to recommend a smaller TOE.

## Components

EAL7 has 26 assurance components in six classes: ASE 7, ADV 6, AGD 2, ALC 6, ATE 4,
AVA 1. The order of this table is the order of the package used by every report
(the roll-up table of the ETR lists the components in it).

| Class | Components |
|---|---|
| ASE, Security Target evaluation | ASE_INT.1, ASE_SPD.1, ASE_ECD.1, ASE_CCL.1, ASE_OBJ.2, ASE_REQ.2, ASE_TSS.1 |
| ADV, Development | ADV_ARC.1, ADV_FSP.6, ADV_IMP.2, ADV_INT.3, ADV_SPM.1, ADV_TDS.6 |
| AGD, Guidance documents | AGD_OPE.1, AGD_PRE.1 |
| ALC, Life-cycle support | ALC_CMC.5, ALC_CMS.5, ALC_DEL.1, ALC_DVS.2, ALC_LCD.2, ALC_TAT.3 |
| ATE, Tests | ATE_COV.3, ATE_DPT.4, ATE_FUN.2, ATE_IND.3 |
| AVA, Vulnerability assessment | AVA_VAN.5 |

ADV_FSP.6, ADV_TDS.6, ATE_DPT.4 and ATE_IND.3 have no CEM work units; their
derived work units and methods are in `derived-methods.md`. The full denominator,
210 rows, is `workunits-eal7.tsv`.

## Dependencies

The 47 edges, each dependency replaced by the component of the same family that
EAL7 includes. `dependencies-eal7.tsv` has one row per edge, with the dependency as
Part 3 states it in its `part3_edge` column; the linter and the roll-up read that
file, not this table.

| Component | Depends on (as included in EAL7) |
|---|---|
| ASE_INT.1, ASE_SPD.1, ASE_ECD.1 | — |
| ASE_CCL.1 | ASE_INT.1, ASE_ECD.1, ASE_REQ.2 |
| ASE_OBJ.2 | ASE_SPD.1 |
| ASE_REQ.2 | ASE_OBJ.2, ASE_ECD.1 |
| ASE_TSS.1 | ASE_INT.1, ASE_REQ.2, ADV_FSP.6 |
| ADV_ARC.1 | ADV_FSP.6, ADV_TDS.6 |
| ADV_FSP.6 | ADV_TDS.6, ADV_IMP.2 |
| ADV_IMP.2 | ADV_TDS.6, ALC_TAT.3, ALC_CMC.5 |
| ADV_INT.3 | ADV_IMP.2, ADV_TDS.6, ALC_TAT.3 |
| ADV_SPM.1 | ASE_OBJ.2, ASE_REQ.2, ADV_FSP.6 |
| ADV_TDS.6 | ADV_FSP.6 |
| AGD_OPE.1 | ADV_FSP.6 |
| AGD_PRE.1 | — |
| ALC_CMC.5 | ALC_CMS.5, ALC_DVS.2, ALC_LCD.2 |
| ALC_CMS.5, ALC_DEL.1, ALC_DVS.2, ALC_LCD.2 | — |
| ALC_TAT.3 | ADV_IMP.2 |
| ATE_COV.3 | ADV_FSP.6, ATE_FUN.2 |
| ATE_DPT.4 | ADV_ARC.1, ADV_TDS.6, ADV_IMP.2, ATE_FUN.2 |
| ATE_FUN.2 | ATE_COV.3 |
| ATE_IND.3 | ADV_FSP.6, AGD_OPE.1, AGD_PRE.1, ATE_COV.3, ATE_FUN.2 |
| AVA_VAN.5 | ADV_ARC.1, ADV_FSP.6, ADV_TDS.6, ADV_IMP.2, AGD_OPE.1, AGD_PRE.1, ATE_DPT.4 |

A dependency names the lowest qualifying level, and a higher component of the same
family satisfies it: ADV_TDS.6 satisfies the ADV_TDS.1, ADV_TDS.3 and ADV_TDS.4
that Part 3 names. The map has cycles (ADV_FSP.6 and ADV_TDS.6 depend on each
other; ATE_COV.3 and ATE_FUN.2 too). A component with a dependency that is not PASS
cannot be PASS; the roll-up of `cc7-sl/references/report-format.md` computes this
and makes the cycles harmless.

## Developer deliverables checklist

The intake list of a readiness pass. Each item is evidence the developer side
supplies; under the `cc` driver it is written under `PREFIX-cc7/evidence/<CLASS>/`
by the developer of record when a gap document asks for it (two names are pinned:
`evidence/ASE/ST.md` and `evidence/ADV/ADV_FSP.md`).

**ASE, the Security Target**
- [ ] ST introduction: ST and TOE references, TOE overview and description
- [ ] Conformance claims and their rationale
- [ ] Security problem definition: threats, organisational security policies, assumptions
- [ ] Security objectives for the TOE and its environment, with the rationale to the problem definition
- [ ] Extended components definitions, if any requirement is extended
- [ ] Security functional requirements with their rationale (dependencies met or justified), one home line per SFR
- [ ] TOE summary specification

**ADV, development**
- [ ] Security architecture description: self-protection, domain separation, non-bypassability, secure initialisation
- [ ] Functional specification: every TSFI in a formal style with explanatory text, its parameters, actions and error messages, the rationale for error messages not tied to a TSFI, the tracing of SFRs to TSFIs; one home line per TSFI
- [ ] TOE design: subsystems and modules, semiformal descriptions, the formal specification of the subsystems, the mapping from TSFIs to the design, the proof that the design refines the functional specification
- [ ] Formal security policy model: the SFR policies modelled, the properties proved, the correspondence to the functional specification (the Lean model and its build)
- [ ] The whole implementation representation and its mapping to the design
- [ ] TSF internals description and the justification of its structure and complexity

**AGD, guidance**
- [ ] Operational user guidance for every user role
- [ ] Preparative procedures: acceptance and secure installation

**ALC, life cycle**
- [ ] CM plan, an automated CM system in use, evidence of its use, a unique TOE reference, acceptance procedures
- [ ] Configuration list covering the TOE, the evaluation evidence, the parts, the implementation representation, flaw reports and the development tools
- [ ] Delivery procedures and evidence of their use
- [ ] Development security documentation and the justification that its measures are sufficient
- [ ] A standardised, measurable life-cycle model and the metrics it produced
- [ ] Development tools, their documentation, and implementation standards for all parts of the TOE

**ATE, tests**
- [ ] Test documentation: plans, expected results, actual results, ordering dependencies
- [ ] Coverage analysis: every TSFI tested, completeness shown
- [ ] Depth analysis: tests against subsystems, modules and the implementation representation
- [ ] The TOE suitable for testing, and resources equivalent to the developer's

**AVA, vulnerability assessment**
- [ ] The TOE for testing and all the evidence above, available to the analyst
- [ ] (Evaluator side) a methodical vulnerability analysis, penetration tests, their results and the attack-potential rating of every scenario

## Attack potential (AVA_VAN.5)

AVA_VAN.5 requires resistance to attackers with **High** attack potential. The
method is in CEM:2022 Annex B (informative, *Vulnerability assessment*); read it in
`cc-specs/text/CEM2022.txt`, do not work from memory:

- **B.5**, *When attack potential is used*: which scenarios need a calculation.
- **B.6**, *Calculating attack potential*: motivation, then the factors that
  characterise the effort of identifying and exploiting a vulnerability. There are
  five: **elapsed time**, **specialist expertise**, **knowledge of the TOE**,
  **window of opportunity** (access to the TOE) and **equipment**. Table B.2 gives
  a value per level of each factor; the values of a scenario are summed.
- **Table B.3**, *Rating of vulnerabilities and TOE resistance* (in B.6): maps the
  sum to the attack potential needed to exploit the scenario, and to the AVA_VAN
  components that a TOE broken by such a scenario meets or fails.
- **B.7**, *Example calculation for direct attack*.

Take the values and thresholds from those tables in the corpus. The rule that
matters here: a scenario that succeeds with an attack potential that the table
rates High or below contradicts AVA_VAN.5, which then fails; only a scenario rated
beyond High may remain as a residual, and that rating is an exemption
(`BEYOND-HIGH`), attested by a human only. The CEM itself says the table values
are not mathematically proven and may need adjusting with the evaluation
authority; this process has none, which the report states.
