# `calc.xlsx` Logic Audit

Audit date: 2026-08-07

## Verdict

The app preserves the supplied workbook's explicit patient-group branches,
legacy K constants, arithmetic, and published age-comparison values. It corrects
the workbook's broken `(A)nak` boundaries and unsafe lookup and measurement
behavior. The app preserves the workbook inputs, primary outputs, and legacy
percentage calculations while replacing the two misleading patient-facing
percentage rows with conditional, neutral comparison messaging.

This remains a corrected legacy-workbook method, not a clinically validated
equation. The app keeps the visible warning `Metode lama dari lembar kerja—belum
divalidasi secara klinis`, and the workbook's unresolved clinical assumptions
still require specialist review.

## Workbook structure

All five sheets use the same cells and formulas:

| Label cell | Value/formula cell | Exact workbook label | Role |
| --- | --- | --- | --- |
| `A1` | `B1` | `(P)reterm / (T)erm / (I)nfant / (A)nak` | Patient-group code: `P`, `T`, `I`, or `A` |
| `A2` | `B2` | `Jenis Kelamin` | Sex code: `L` male or `P` female |
| `A3` | `B3` | `Usia` | Numeric age |
| `A4` | `B4` | `(B)ulan / (T)ahun` | Age-unit code: `B` months or `T` years |
| `A5` | `B5` | `Tinggi Badan (cm)` | Height in centimeters |
| `A6` | `B6` | `Serum Kreatinin (mg/dL)` | Serum creatinine in mg/dL |
| `A8` | `B8` | `Konstanta` | Selected K constant |
| `A9` | `B9` | `e-LFG` | `K × height ÷ serum creatinine` |
| `A10` | `B10` | `Penurunan dari baseline (%)` | Percentage difference from `Rerata bawah` |
| `A11` | `B11` | `Penurunan dari midline (%)` | Percentage difference from the central/mean value |
| `A13` | `B13` | `Rerata atas` | Mean plus one standard deviation lookup |
| `A14` | `B14` | `Rerata bawah` | Mean minus one standard deviation lookup |
| `A15` | `B15` | `Median` | Published mean lookup despite the label |
| `A16` | `B16` | `SD` | Standard-deviation lookup |

`B1` is an authoritative input, not a category that can be reconstructed from
age. The `B8` formula first checks `B1`; the `P`, `T`, and `I` branches directly
select `0.27`, `0.33`, and `0.45`. Numeric age and sex are consulted only inside
the `A` branch.

The remaining `(A)nak` constants are `0.55` for ages labeled 2–12,
`0.55` for females labeled 13–21, and `0.70` for males labeled 13–21. The month
and year comparison values in the app are exact copies of the workbook.

## Confirmed workbook defects and terminology caveats

1. Within the `A` branch, K selection checks the numeric age but ignores the age
   unit in `B4`. For example, `13 months` can enter an adolescent branch.
2. The child formula uses `age > 2` and `age < 12`, so exact ages 2 and 12 fail
   despite the label saying 2–12 years.
3. The next branch tests only `age > 12`; it has no upper limit even though the
   sex-specific constant labels end at 21 years.
4. Approximate VLOOKUP silently reuses the final month or year row above 12
   months or 34 years instead of rejecting the unsupported age.
5. `B9` suppresses output only when both measurements are blank. A partial
   measurement, zero creatinine, negative values, and non-finite values are not
   handled safely.
6. The workbook has no guard against a non-finite calculated result.
7. `Penurunan dari baseline (%)` is not change from a patient's baseline. It is
   `(e-LFG − lower comparison value) ÷ lower comparison value`.
8. The central comparison column is labeled `Median`, but the matching
   published table reports a mean and standard deviation. The lower and upper
   values equal mean minus and plus one standard deviation.
9. The workbook does not identify the formula version, primary source, or
   creatinine assay.

The absence of P/T/I-specific age and age-unit limits is a separate unresolved
clinical limitation. The workbook deliberately selects those three constants
from `B1` without an age gate, so the app must not invent one.

The calculations in items 7 and 8 are preserved in the domain for workbook
compatibility, not treated as correct statistical descriptions or displayed
unconditionally. `baseline` means `Rerata bawah`, `midline` means the
central/mean value, and the workbook's `Median` value is the published mean.
Neither legacy percentage describes a change from an earlier patient
measurement, and the mean-based `midline` percentage is not patient-facing.

## Corrected app behavior

- Expose a required `(P)reterm / (T)erm / (I)nfant / (A)nak` Picker above `Usia`
  with `(P)reterm`, `(T)erm`, `(I)nfant`, and `(A)nak`. It defaults to
  `(P)reterm`; P/T/I/A is never inferred from age.
- Remove `Status kelahiran`. Preterm and term are patient-group choices.
- Keep `(P)reterm / (T)erm / (I)nfant / (A)nak`, `Usia` with the
  `(B)ulan / (T)ahun` selector, `Tinggi Badan (cm)`, and
  `Serum Kreatinin (mg/dL)` as the four regular rows.
- Show `Jenis Kelamin` only for `(A)nak` aged `13...21 tahun`.
  It is initially unselected when required and is not required for any P/T/I
  branch or for `(A)nak` ages `2...12` years.
- For P/T/I, use the selected group's fixed K at any age covered by the bounded
  comparison tables: `0...12 months` or `1...34 years`. These are lookup
  boundaries, not clinically established P/T/I eligibility rules.
- For `(A)nak`, require years, use inclusive ages `2...12` with K
  `0.55`, require sex at `13...21`, and reject every other age or unit.
- Reject ages outside the comparison tables instead of reproducing Excel's
  unbounded approximate-VLOOKUP behavior.
- Require both height and serum creatinine to be finite and greater than zero.
  Reject the calculation if e-LFG or a derived percentage is non-finite, or if
  e-LFG underflows to zero; preserve representable subnormal ratios.
- Retain full calculation precision. Normally format every displayed result and
  comparison value to exactly two fractional digits using Indonesian decimal
  notation. Use that format for percentages except for the positive-deficit
  threshold below. Always classify the full-precision e-LFG, never its rounded
  display value.
- Preserve the patient-facing output labels `e-LFG`, `Konstanta`, `Rerata atas`,
  `Rerata bawah`, `Median`, and `SD`. Preserve both legacy percentage
  calculations in the domain for workbook compatibility, but do not display
  them unconditionally.
- Classify e-LFG against the full-precision age-based comparison span as
  `Di bawah rentang pembanding`, `Dalam rentang pembanding`, or
  `Di atas rentang pembanding`. Treat exact equality as within. Construct the
  lower tolerance endpoint with exactly four `nextDown` calls from the lower
  boundary and the upper endpoint with exactly four `nextUp` calls from the
  upper boundary. The first through fourth adjacent representable `Double`
  values outside either boundary remain within; the fifth below the lower
  boundary is below and the fifth above the upper boundary is above.
- Hide both legacy percentage rows within the span. Below the span, show one
  positive `(lower - e-LFG) / lower * 100` value as
  `NN,NN% di bawah batas bawah` when it is at least `0.01%`. Show a genuine
  positive deficit under `0.01%` as `<0,01% di bawah batas bawah`, never
  `0,00% di bawah batas bawah`. Its accessibility value is
  `kurang dari 0,01 persen di bawah batas bawah rentang pembanding`. Percentages
  are exclusive to below-range results. Above the span, show no percentage. If
  a genuinely above-range raw e-LFG and the upper boundary both format to the
  same two-decimal value and their positive difference is under
  `0.01 mL/menit/1,73 m²`, show the non-percentage qualifier
  `<0,01 di atas batas atas`; its accessibility value is `kurang dari 0,01
  mililiter per menit per 1,73 meter persegi di atas batas atas rentang
  pembanding`. Do not show that qualifier for an ordinary above-range result
  whose displayed e-LFG is visibly greater than the displayed upper boundary.
  Never show the mean-based `midline` percentage to patients.
- Show the neutral status near e-LFG and the comparison span on the main result
  card, and apply the same conditional below-bound percentage and tiny-above
  qualifier behavior in `Rincian perhitungan`. The details qualifier uses the
  always-stacked label `Perbandingan dengan batas atas`. Provide matching
  accessibility descriptions for the status, below-bound percentage, and
  tiny-above qualifier.
- Keep visible that `Median` contains the published mean and that the
  lower-to-upper span is not a diagnostic reference interval. Use only neutral
  comparison copy and no diagnostic colors for the status.

## Supplied workbook fixtures

The five worksheet inputs map to the explicit patient groups below. The e-LFG
values shown are the corrected app's full-precision calculation results.

| Worksheet | P/T/I/A | Usia | Tinggi Badan (cm) | Serum Kreatinin (mg/dL) | Workbook behavior | Corrected e-LFG |
| --- | --- | --- | ---: | ---: | --- | ---: |
| Olivia Wulan | `(I)nfant` | 11 months | 68 | 0.35 | Valid | 87.42857142857143 |
| Allysia | `(I)nfant` | 5 months | 48 | 1.24 | Valid | 17.41935483870968 |
| Astana | `(A)nak` | 9 years | 125 | 0.6 | Valid | 114.58333333333334 |
| Ziviliya | `(A)nak` | 12 years | 150 | 4.4 | `Usia salah` / `#VALUE!` | 18.75 |
| Ghea | `(A)nak` | 12 years | 130 | 1.68 | `Usia salah` / `#VALUE!` | 42.55952380952381 |

Olivia Wulan, Allysia, and Astana must continue to match the workbook at full
calculation precision. Ziviliya and Ghea must calculate successfully with K
`0.55`; reproducing their age-12 spreadsheet error would be incorrect.

For patient-facing comparison messaging, Olivia Wulan (`87.43` against
`84.00–108.40`) and Astana (`114.58` against `88.40–131.60`) are
`Dalam rentang pembanding` and show no percentage. Allysia (`17.42` against a
`65.10` lower boundary) is `Di bawah rentang pembanding` and shows
`73,24% di bawah batas bawah`. Exact equality and the first through fourth
adjacent representable `Double` values outside either boundary are within the
span; the fifth outside value is below or above. An ordinary value farther above
the upper boundary shows `Di atas rentang pembanding` without a percentage or
qualifier.

For the tiny-above regression, `(A)nak`, 9 years, height `165.1 cm`, and
creatinine `0.69 mg/dL` produce a full-precision e-LFG of approximately
`131.601449`. It is genuinely above the `131.6` upper boundary although both
normally display as `131,60`; the UI therefore shows `<0,01 di atas batas atas`
as a non-percentage qualifier and shows no percentage.

## Unresolved clinical decisions

The workbook supplies no group-specific valid-age or valid-unit rules for
`(P)reterm`, `(T)erm`, or `(I)nfant`. Pending clinical review, the app
therefore accepts each of those explicitly selected groups only when age is
covered by the comparison tables (`0...12 months` or `1...34 years`). This can
permit clinically unexpected group/age combinations. It is workbook-faithful
software behavior, not evidence that those combinations are clinically valid.

The retained constants also do not identify a single current equation. In
particular, current resources distinguish neonatal equations from pediatric
equations and require attention to creatinine-assay standardization. The 2009
bedside CKiD equation uses a coefficient of `0.413`; current CKiD U25 equations
use age- and sex-dependent coefficients, and a term-neonate equation uses
`0.31`. Those are materially different from the workbook's constants and are
not substituted by this app.

Before clinical release, a pediatric nephrologist or laboratory owner must
choose and document:

- eligible ages, units, and patient populations for each P/T/I group;
- serum-creatinine assay and calibration;
- whether the legacy age-comparison table should be shown;
- whether the app is for screening, longitudinal monitoring, or another use;
- whether any population outside the corrected `(A)nak` `2...21 years`
  branch needs a separately specified formula.

Primary references:

- [NIDDK: eGFR equations for children, adolescents, and young adults](https://www.niddk.nih.gov/research-funding/research-programs/kidney-clinical-research-epidemiology/laboratory/glomerular-filtration-rate-equations/children-adolescents-young-adults)
- [Schwartz et al., 2009 bedside CKiD equation](https://pmc.ncbi.nlm.nih.gov/articles/PMC2653687/)
- [Term-neonate eGFR equation individual participant data meta-analysis](https://pmc.ncbi.nlm.nih.gov/articles/PMC9257816/)
