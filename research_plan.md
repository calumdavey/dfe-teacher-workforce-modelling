# DfE Teacher Workforce Modelling — NIoT Research Project Plan

*Draft: 2026-04-21*

## 1. Motivation

In March 2026 DfE published its latest Teacher Workforce Model (TWM) outputs, alongside postgraduate initial teacher training (PGITT) "need" figures for 2026/27. Two shifts make this politically and operationally important for NIoT:

1. **Headline fall in PGITT need.** Total need for 2026/27 is 20,800 trainees — a 22.7% reduction on 2025/26 (primary −27.8% to 5,520; secondary −20.7% to 15,280).
2. **Policy framing shift.** As the TES reported, DfE has moved away from fixed recruitment "targets" toward publishing modelled "need" figures that providers can use but are not obliged to hit. Critics argue this risks masking persistent subject-level shortages (Music, Physics, RE most commented on).

For NIoT the question is not whether national need has fallen, but **whether schools serving the most deprived communities are still under-served by the teacher supply pipeline**, and what that implies for recruitment, ITT partnerships and regional delivery.

## 2. Cold-spot definition

We define a **cold spot** as *a school (or cluster of schools) serving a high proportion of children from deprived backgrounds*, operationalised using the **Index of Multiple Deprivation (IMD)** for the location of the school. The logic: teacher supply problems that fall on already-deprived communities compound existing disadvantage, and this is the population NIoT is most concerned to serve.

Practical operationalisation:
- Use the **IMD decile/rank for the LSOA of each school's postcode** (via GIAS → postcode → LSOA → IMD).
- Schools in IMD decile 1–2 (most deprived 20%) are our primary cold-spot population; deciles 3–4 are a secondary band for sensitivity.
- Alternative / cross-check indicators: **IDACI** (Income Deprivation Affecting Children Index — arguably a sharper measure of child deprivation than overall IMD) and school-level **%FSM / %FSM6**. We will report IMD as the headline and use IDACI/FSM as robustness checks.
- Aggregate to LA and region for maps; keep school-level data for within-LA analysis where possible.

## 3. Research questions

Three linked questions, in priority order:

**Q1. Cold-spot supply.** Within schools in the most deprived IMD deciles (1–2), what does teacher supply look like — vacancy rates, temporarily filled posts, leaver rates, subject coverage — compared with schools in the least deprived deciles? Are the gaps widening or narrowing over the 3–5-year window?

**Q2. Subject targeting in cold spots.** Which secondary subjects show the biggest supply gap *specifically in cold-spot schools*? Are the subjects most discussed nationally (Music, Physics, RE) the same ones that matter most for deprived-community schools, or is the priority list different?

**Q3. Regional targeting.** Where are the cold-spot schools concentrated, and how does that overlay with the DfE TWM's regional demand projections? Which LA/region combinations should NIoT prioritise for recruitment and partnership activity?

## 4. Data sources

**Teacher workforce side** — DfE Explore Education Statistics, "Teacher demand and postgraduate trainee need: 2026-27":
- **Teacher Workforce Analysis Dashboard** — for sense-checking regional patterns.
- **Underlying data (ZIP)** — CSVs of demand, supply and PGITT need by subject and phase.
- **Excel workbook: "Calculation of 2026-27 PGITT trainee need"** — methodology and subject working.

Supplementary workforce data:
- **School Workforce Census** — school-level vacancies, temporarily filled posts, leaver rates, subject coverage.
- **ITT Census** — historic PGITT recruitment against need, 5-year window.

**Deprivation side:**
- **English Indices of Deprivation (IMD 2019, or latest release)** — MHCLG, LSOA-level ranks and deciles.
- **IDACI** — income deprivation affecting children index, same release.
- **Get Information About Schools (GIAS)** — urn-level school postcodes and characteristics, needed to join schools to LSOAs.
- **ONS postcode-to-LSOA lookup** — to attach IMD to each school.
- **School-level %FSM / %FSM6** — from DfE school census, for cross-check.

**Commentary / framing:**
- TES article on DfE dropping fixed ITT targets.
- Existing NIoT/EPI/NFER research on deprivation and teacher supply, for comparison.

Scope: England, state-funded mainstream primary and secondary; 21 secondary subjects; projection horizon 2026/27 and 2027/28.

## 5. Method

A short, reproducible analysis — not a modelling exercise. The TWM has already modelled demand; our job is to re-cut it through a deprivation lens.

**Step 1 — Build the cold-spot classifier.** Join GIAS → postcode → LSOA → IMD decile. Classify every English state-funded mainstream primary/secondary school by IMD decile. Produce descriptive counts (schools, pupils, FTE) by decile and region. Cross-check with IDACI and %FSM6.

**Step 2 — Acquire and tidy workforce data.** Download the DfE ZIP + Excel and the School Workforce Census. Build a long-format dataset at the finest granularity available: ideally `school × year × subject × post-type`, otherwise `LA × year × subject × phase`. Attach the cold-spot classifier.

**Step 3 — Cold-spot supply gap (Q1).** Compare workforce indicators — vacancy rate, temporarily-filled rate, leaver rate, qualified-teacher share, non-specialist teaching rate — between IMD decile 1–2 schools and decile 9–10 schools. Trend over 3–5 years. Report as a single descriptive table plus a small set of charts.

**Step 4 — Subject gap within cold spots (Q2).** For each secondary subject, compute the supply-gap indicator in IMD 1–2 schools and compare with the national picture. Flag subjects where the deprivation gap is largest (which may or may not coincide with the nationally-discussed subjects).

**Step 5 — Regional concentration (Q3).** Map: (a) density of cold-spot schools by LA/region; (b) overlay with DfE TWM regional demand projections for 2026/27 and 2027/28. Identify LA/region priority cells for NIoT.

**Step 6 — Sensitivity.** Re-run the classifier with IDACI and with school-level %FSM6 in place of LSOA-IMD. Check whether the priority LAs are stable. Document TWM assumptions (pupil projections, retention improvement) that affect demand-side inputs.

Tooling: R (tidyverse, sf for spatial joins and mapping), with Python only where easier. Version control in the project folder; outputs to `/outputs`. All data-acquisition steps scripted so the analysis can be re-run when DfE/IMD update.

## 6. Deliverables

Short and decision-useful, pitched at NIoT executive audience:

1. **Briefing note (~4 pp)** — supply gap in IMD 1–2 schools vs rest; top subject gaps in cold spots; priority LAs/regions; 3–4 implications for NIoT recruitment and partnership strategy.
2. **Maps** — density of cold-spot schools by LA; overlay with DfE TWM regional demand.
3. **Reproducible analysis folder** — scripts, tidied data, README so the analysis can be refreshed when DfE or IMD release updates.
4. **Discussion slide (1 page)** — for internal NIoT meeting, summarising priorities.

## 7. Scope limits

- England only.
- Mainstream state-funded primary and secondary only (excludes special, AP, independent).
- Uses DfE modelled outputs as given — we are not rebuilding the TWM.
- Cold spot defined at school level via LSOA-IMD; we do not model individual pupil deprivation.
- Short project: target ~2 weeks of analyst time.

## 8. Risks / things to watch

- **IMD vintage.** IMD 2019 is the most recent release at time of writing; deprivation patterns may have shifted. Note in the briefing and where possible cross-check with IDACI / up-to-date %FSM6.
- **Sorting effects.** Schools in deprived LSOAs may draw pupils from wider catchments; LSOA-IMD of the school site is a proxy, not a perfect measure of the pupil intake. IDACI and %FSM6 cross-checks address this.
- **Framing risk.** DfE's move away from fixed targets means "need" is less binding; we should phrase findings as supply-gap in deprived communities, not simple under-recruitment.
- **Subject granularity.** Some subjects have small n at the school-decile level; aggregate where needed and be honest about uncertainty.
- **Retention assumption.** DfE's 2026/27 need figure assumes continued retention improvement; flag this as a sensitivity.

## 9. Next steps

1. Download the DfE ZIP + Excel workbook; confirm available granularity (school, LA, region).
2. Pull GIAS, postcode-to-LSOA lookup, and IMD 2019 (plus IDACI) — build the cold-spot classifier.
3. Pull 5-year School Workforce Census and ITT Census.
4. Share a first cut of the decile 1–2 vs decile 9–10 comparison (Step 3) for internal review before going further.
