# GFRApp v1 Calculation Specification

This document records the supplied workbook behavior and the deliberate safety
corrections implemented by the app. It is an implementation specification, not
a clinical endorsement. The user interface must continue to show
`Metode lama dari lembar kerja—belum divalidasi secara klinis`.

## Workbook inputs versus app inputs

The workbook exposes six editable fields with these exact labels:
`(P)reterm / (T)erm / (I)nfant / (A)nak`, `Jenis Kelamin`, `Usia`,
`(B)ulan / (T)ahun`, `Tinggi Badan (cm)`, and `Serum Kreatinin (mg/dL)`. P/T/I/A
is a genuine independent input: `P`, `T`, and `I` directly select their K
constants, while `A` selects the age- and conditionally sex-dependent child
branch. It must not be reconstructed from age.

The app preserves those exact input labels. Its four regular rows are the
required `(P)reterm / (T)erm / (I)nfant / (A)nak` Picker, `Usia` with the
`(B)ulan / (T)ahun` Picker, `Tinggi Badan (cm)`, and `Serum Kreatinin (mg/dL)`.
`Status kelahiran` is not an input. A fifth `Jenis Kelamin` row appears only
when `(A)nak` is selected and age is `13...21 tahun`.

The P/T/I/A selection defaults to `(P)reterm` to make the required segmented
control's selected state explicit. `Jenis Kelamin` is initially unselected when
required; the app must not silently choose `Perempuan`. No result is calculated
until every applicable input is present.

## Domain input and requirements

The calculation-domain `GFRInput` requires a `PatientGroup` value:

- `pretermNeonate`
- `termNeonate`
- `infant`
- `childOrAdolescent`

The ViewModel keeps the `(P)reterm / (T)erm / (I)nfant / (A)nak` selection
optional for defensive state handling, but initializes it to `(P)reterm` and
must not construct a calculation input if it is ever missing. There is no
`BirthStatus` field.
`GFRInputRequirements` depends on both patient group and age:

- `(P)reterm`, `(T)erm`, and `(I)nfant` never require sex.
- `(A)nak` ages `2...12 years` do not require sex.
- `(A)nak` ages `13...21 years` require sex.
- Other `(A)nak` age/unit combinations are unsupported.

## Inputs and validation

- `Usia` is a whole-number value with an explicit `(B)ulan / (T)ahun` unit.
- `Tinggi Badan (cm)` is required and must be finite and greater than zero.
- `Serum Kreatinin (mg/dL)` is required and must be finite and greater than
  zero.
- Both measurements must be present before calculation.
- The selected age must have a bounded comparison-table entry: `0...12 months`
  or `1...34 years`. Every other reference age is rejected.

The comparison-table boundary and formula eligibility are distinct rules:

- `(P)reterm`, `(T)erm`, and `(I)nfant` have no workbook-defined
  group-specific age or age-unit limits. The app accepts these selected groups
  only at the bounded comparison-table ages above and does not invent narrower
  limits. This behavior remains pending clinical review.
- `(A)nak` alone requires age unit years and age `2...21`. Months, ages
  below 2, and ages above 21 are rejected for that group even when a comparison
  row exists.

Consequently, a P/T/I selection at `22...34 years` remains software-supported
by the legacy group branch and year comparison table, while `(A)nak` at
the same age is rejected. This distinction is workbook-faithful but not a claim
of clinical suitability.

## K selection

The app uses only the legacy constants visible in the supplied workbook:

| Workbook Picker option | Applicable formula condition | K |
| --- | --- | ---: |
| `(P)reterm` | Any bounded comparison-table age | 0.27 |
| `(T)erm` | Any bounded comparison-table age | 0.33 |
| `(I)nfant` | Any bounded comparison-table age | 0.45 |
| `(A)nak` | `2...12 years`; `Jenis Kelamin` not required | 0.55 |
| `(A)nak` | `13...21 years`, Perempuan | 0.55 |
| `(A)nak` | `13...21 years`, Laki-laki | 0.70 |

The first three rows are controlled only by explicit Patient group after the
common comparison-age check. Neither neonatal status nor infant status is
inferred from age.

The workbook's `(A)nak` branch ignores age unit, excludes exact ages 2 and 12 with
strict inequalities, and continues its sex-specific branch above age 21. The
app treats those behaviors as spreadsheet defects: it requires years, includes
2 and 12, and caps the branch at 21.

## Formula and numeric safety

```text
e-LFG = K * heightCM / serumCreatinineMgDL
```

The displayed value is in `mL/menit/1,73 m²`. After applying the input guards,
the app also rejects a non-finite e-LFG or derived percentage, including numeric
overflow, and rejects a zero result caused by numeric underflow. Subnormal
operands are rearranged only when needed to preserve a representable ratio;
the formula and constants remain unchanged. Full precision is retained for all
calculations and for comparison classification. The Indonesian UI normally
formats every displayed result and comparison value to exactly two fractional
digits. Percentages use the same two-decimal format except for the narrowly
specified positive-deficit threshold below.

## Published age-comparison values

The selected age unit controls which bounded table is used, preserving the
distinction between `12 months` and `1 year`. Approximate lookup beyond the
first or final supported age is not allowed.

The workbook's central values correspond to published means, and its lower and
upper values equal mean minus and plus one standard deviation. The app preserves
the exact workbook output labels `Rerata atas`, `Rerata bawah`, `Median`, and
`SD`. The value shown as `Median` is nevertheless the published mean, not a
statistical median; an on-screen terminology note states that correction. The
displayed lower-to-upper span is not a diagnostic reference interval.

### Months

| Usia | Rerata atas | Rerata bawah | Median | SD |
| --- | ---: | ---: | ---: | ---: |
| 0...3 months | 77.8 | 43.0 | 60.4 | 17.4 |
| 4...6 months | 109.7 | 65.1 | 87.4 | 22.3 |
| 7...12 months | 108.4 | 84.0 | 96.2 | 12.2 |

### Years

| Usia | Rerata atas | Rerata bawah | Median | SD |
| --- | ---: | ---: | ---: | ---: |
| 1...2 years | 122.5 | 87.9 | 105.2 | 17.3 |
| 3...4 years | 129.7 | 92.7 | 111.2 | 18.5 |
| 5...6 years | 132.7 | 95.5 | 114.1 | 18.6 |
| 7...8 years | 129.6 | 93.0 | 111.3 | 18.3 |
| 9...10 years | 131.6 | 88.4 | 110.0 | 21.6 |
| 11...12 years | 135.3 | 97.5 | 116.4 | 18.9 |
| 13...15 years | 133.3 | 101.1 | 117.2 | 16.1 |
| 16...34 years | 125.0 | 99.0 | 112.0 | 13.0 |

## Legacy workbook comparisons and patient-facing status

```text
Penurunan dari baseline (%) =
    (e-LFG - lowerComparisonValue) / lowerComparisonValue * 100

Penurunan dari midline (%) =
    (e-LFG - meanComparisonValue) / meanComparisonValue * 100
```

These legacy calculations may remain in the domain for workbook compatibility.
`baseline` is `Rerata bawah`, while `midline` is the central comparison value
labeled `Median` by the workbook but sourced from the published mean. Positive
legacy values mean e-LFG is above the applicable comparison value; negative
values mean it is below. Neither percentage is a decline from a patient's prior
result or a longitudinal baseline, and neither is displayed unconditionally.

The patient-facing comparison instead classifies the full-precision e-LFG as:

```text
lowerToleranceEndpoint =
    nextDown(nextDown(nextDown(nextDown(lowerComparisonValue))))

upperToleranceEndpoint =
    nextUp(nextUp(nextUp(nextUp(upperComparisonValue))))

Dalam rentang pembanding     when lowerToleranceEndpoint <= e-LFG
                             and e-LFG <= upperToleranceEndpoint
Di bawah rentang pembanding  when e-LFG < lowerToleranceEndpoint
Di atas rentang pembanding   when e-LFG > upperToleranceEndpoint
```

The boundary comparisons are inclusive. Each tolerance endpoint is constructed
by calling `nextDown` or `nextUp` exactly four times, so the exact boundary and
the first through fourth adjacent representable `Double` values outside it are
within. The fifth `nextDown` value below the lower boundary is classified below;
the fifth `nextUp` value above the upper boundary is classified above. This is
a directional representable-value window, not a fixed decimal or percentage
epsilon. The calculation is never rounded before classification. For example,
the `(I)nfant`, 11-month calculation with height `72.8 cm` and creatinine
`0.39 mg/dL` evaluates to approximately `83.999999999999986` instead of its
mathematical result `84.0`; that real `84.0.nextDown` formula regression is
within the lower boundary, `percentBelowLowerBoundary` is `nil`, and no
percentage is displayed.

The status appears near e-LFG and the comparison range on the main result card
and is repeated in `Rincian perhitungan`. Because the span is not a diagnostic
reference interval, the UI uses only neutral comparison copy and no diagnostic
colors.

Within the span, both legacy percentage rows are hidden. Below the span, the UI
shows exactly one positive percentage:

```text
(lowerComparisonValue - e-LFG) / lowerComparisonValue * 100
```

For a deficit of `0.01%` or more, it is presented using the existing Indonesian
two-decimal format: `NN,NN% di bawah batas bawah`. A genuine positive deficit
under `0.01%` is instead presented as `<0,01% di bawah batas bawah`, never
`0,00% di bawah batas bawah`; its accessibility value is
`kurang dari 0,01 persen di bawah batas bawah rentang pembanding`. Thus the
11-month `(I)nfant` example with height `112 cm` and creatinine
`0.60001 mg/dL` remains below the range but uses the threshold presentation.

Percentages remain exclusive to below-range results. Above the span, the status
is shown without a percentage. A genuinely above-range raw e-LFG that is hidden
by standard two-decimal formatting receives a non-percentage qualifier only when
the formatted e-LFG equals the formatted upper boundary and their positive
difference is under `0.01 mL/menit/1,73 m²`. The visible value is
`<0,01 di atas batas atas`; its VoiceOver value is `kurang dari 0,01 mililiter
per menit per 1,73 meter persegi di atas batas atas rentang pembanding`. The main
card and the always-stacked `Perbandingan dengan batas atas` row in `Rincian
perhitungan` use those same values. An ordinary above-range value whose
two-decimal display visibly exceeds the upper boundary has no qualifier. For
the regression input `(A)nak`, 9 years, height `165.1 cm`, and creatinine
`0.69 mg/dL`, the raw e-LFG is approximately `131.601449`; it is above the
`131.6` boundary even though both displayed values are `131,60`, so the
qualifier appears and no percentage does.

The legacy mean-based `midline` percentage is never patient-facing. The status,
the conditional below-bound percentage, and the tiny-above qualifier have
corresponding accessibility descriptions.

## Supplied acceptance example: Olivia Wulan

The calculation retains full precision internally. The UI presents the example
below using Indonesian decimal commas and exactly two fractional digits:

```text
(P)reterm / (T)erm / (I)nfant / (A)nak: (I)nfant
Usia: 11
(B)ulan / (T)ahun: (B)ulan
Tinggi Badan (cm): 68
Serum Kreatinin (mg/dL): 0,35
e-LFG: 87,43 mL/menit/1,73 m²
Status pembanding: Dalam rentang pembanding
Konstanta: 0,45
Rerata atas: 108,40 mL/menit/1,73 m²
Rerata bawah: 84,00 mL/menit/1,73 m²
Median: 96,20 mL/menit/1,73 m²
SD: 12,20 mL/menit/1,73 m²
```

Because Olivia's `87,43` is within the inclusive `84,00–108,40` span, no
percentage is displayed. Astana's `114,58` is likewise within the inclusive
`88,40–131,60` span. Allysia's `17,42` is below the `65,10` lower boundary, so
the UI shows `73,24% di bawah batas bawah`. A result above the upper boundary
shows `Di atas rentang pembanding` without a percentage; only the narrowly
specified formatting-hidden tiny-above case adds its non-percentage qualifier.

`Rincian perhitungan` continues to show the selected `P/T/I/A`, `Konstanta`,
comparison values, neutral status, and the below-bound percentage only when
applicable. See
`WORKBOOK_AUDIT.md` for all five fixture mappings. Olivia Wulan, Allysia, and
Astana match valid workbook results at full precision. Ziviliya and Ghea are
corrected at the workbook's broken inclusive age-12 boundary and must calculate
successfully with K `0.55`.

## Clinical review required before release

- Define clinically eligible ages, age units, and populations for each of the
  `(P)reterm`, `(T)erm`, and `(I)nfant` branches. The workbook supplies none.
- Confirm the source and assay assumptions for every K value.
- Confirm whether the legacy published age-comparison table should be shown.
- Confirm whether any population outside `(A)nak` `2...21 years` needs
  a separately specified formula.
- Confirm whether the original legacy equation should be retained or replaced
  before clinical use.

Until those decisions are made, the exact workbook constants remain unchanged
and the method remains visibly labeled as not clinically validated.
