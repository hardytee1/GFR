# e-LFG Pediatrik

A focused, offline pediatric estimated glomerular filtration rate calculator
built with SwiftUI and native iOS components.

The Indonesian main screen preserves the workbook's input terminology. Its four
regular input rows are the required `(P)reterm / (T)erm / (I)nfant / (A)nak`
selector, `Usia` with the `(B)ulan / (T)ahun` selector, `Tinggi Badan (cm)`, and
`Serum Kreatinin (mg/dL)`. The P/T/I/A selector defaults to `(P)reterm` and is
never inferred from age. `Status kelahiran` is not an input. A fifth row labeled
`Jenis Kelamin` appears only for `(A)nak` aged `13...21 tahun` and is initially
unselected when required. The app does not calculate until every applicable
input is present.

The primary estimate uses the workbook term `e-LFG`. The main result card and
`Rincian perhitungan` classify it against the age-based lower-to-upper comparison
span as `Di bawah rentang pembanding`, `Dalam rentang pembanding`, or
`Di atas rentang pembanding`. Classification always uses the full-precision
e-LFG, never its rounded display value. Exact equality is within the span. The
directional tolerance reaches exactly four adjacent representable `Double`
values outside each boundary: four `nextDown` values below the lower boundary
and four `nextUp` values above the upper boundary remain within. The fifth
outside value is respectively below or above the span. This span is not a
diagnostic reference interval, so the UI uses only neutral comparison language
and does not use diagnostic status styling.

Percentages are exclusive to results below the span. The UI shows one positive
percentage describing the distance below its lower boundary, formatted as
`NN,NN% di bawah batas bawah`. A genuine positive deficit under `0.01%` instead
appears as `<0,01% di bawah batas bawah`, never `0,00% di bawah batas bawah`.
Within or above the span, no comparison percentage is shown. If a genuinely
above-range result is hidden by standard two-decimal formatting—so the raw e-LFG
is greater than the upper boundary, both display strings are equal, and the
positive difference is under `0.01 mL/menit/1,73 m²`—the UI adds the
non-percentage qualifier `<0,01 di atas batas atas`. Its VoiceOver value is
`kurang dari 0,01 mililiter per menit per 1,73 meter persegi di atas batas atas
rentang pembanding`. Ordinary above-range values whose displayed e-LFG visibly
exceeds the upper boundary have no qualifier.

The workbook's legacy `baseline` and `midline` percentage calculations remain
available in the domain for workbook compatibility, but neither is displayed
unconditionally and the mean-based `midline` percentage is not patient-facing.
`Rincian perhitungan` continues to show `Konstanta`, `Rerata atas`, `Rerata
bawah`, `Median`, and `SD`. Displayed results, comparison values, and ordinary
percentages normally use exactly two fractional digits with Indonesian decimal
formatting. The interface information screen retains the warning:
`Metode lama dari lembar kerja—belum divalidasi secara klinis`.

## Requirements

- Xcode 16 or newer
- iOS 17 or newer
- Swift 6

## Open and run

1. Open `GFRApp.xcodeproj` in Xcode.
2. Select the shared `GFRApp` scheme and an iPhone simulator.
3. Run the app with **Command-R** or the tests with **Command-U**.

The calculation domain is also exposed as the Foundation-only `GFRCore` Swift
package target. This keeps its tests runnable without an iOS simulator:

```sh
DEVELOPER_DIR=/Applications/Xcode.app/Contents/Developer xcrun swift test
```

The explicit `DEVELOPER_DIR` is only necessary when `xcode-select` points at the
standalone Command Line Tools instead of Xcode.

## Trial and lifetime unlock

The app uses two StoreKit 2 non-consumable products:

- `com.hardytee.GFRApp.trial14day` — a free product named **14-day Trial**.
  Its verified App Store transaction date starts the 14-day access window.
- `com.hardytee.GFRApp.lifetime` — the paid, one-time **Lifetime Unlock**.
  A verified, non-revoked entitlement permanently opens the calculator.

The trial does not become a paid purchase automatically. When it expires, the
calculator is locked and the customer can explicitly confirm the one-time
lifetime purchase. The paywall also provides **Restore Purchases**. Prices are
always read from StoreKit instead of being hard-coded in the app.

`GFRApp/Resources/Products.storekit` contains local test products and is already
selected in the shared Run scheme. Its `$9.99` lifetime price is only a local
testing placeholder; choose the real price in App Store Connect. In Xcode, use
**Debug > StoreKit > Manage Transactions** to delete, refund, or inspect test
transactions and repeat trial, expiry, restore, and refund scenarios.

Before App Store submission:

1. Accept the Paid Apps agreement and finish tax and banking setup in App Store
   Connect.
2. Create a **Non-Consumable** with product ID
   `com.hardytee.GFRApp.trial14day`, Price Tier 0, and the reference name
   `14-day Trial`.
3. Create a second **Non-Consumable** with product ID
   `com.hardytee.GFRApp.lifetime`, select the intended lifetime price, and add
   all required localizations.
4. Add review screenshots and describe both products and the post-trial lock in
   the app-version review notes. Submit the first in-app purchases with a new
   app version.
5. Test purchase, cancel, Ask to Buy/pending, restore, offline launch, expiry,
   and refund/revocation in Xcode and with a Sandbox Apple Account.
6. Add real, working privacy-policy and support links in the app and in App
   Store Connect before submission.

The access controller trusts only StoreKit-verified transactions. The signed
trial purchase date survives reinstall and follows the customer’s App Store
account. Expiration still compares against the device clock; preventing a
deliberate clock rollback requires a trusted server time plus DeviceCheck or
App Attest.

The spreadsheet rules, fixture mappings, corrected defects, and boundary
assumptions are documented in [`CALCULATION_SPEC.md`](CALCULATION_SPEC.md) and
[`WORKBOOK_AUDIT.md`](WORKBOOK_AUDIT.md).

## Clinical status

This project is a corrected software interpretation of the supplied workbook.
It retains the workbook's explicit patient-group branches and legacy K
constants; it does not claim to implement a current CKiD equation.

The workbook defines no group-specific valid ages or age units for `(P)reterm`,
`(T)erm`, or `(I)nfant`. Pending pediatric-nephrology review, those explicitly
selected groups are accepted only at ages covered by the bounded comparison
tables (`0...12 months` or `1...34 years`); this software behavior is not
evidence of clinical validity. `(A)nak` alone is restricted to `2...21 tahun`,
with `Jenis Kelamin` required at `13...21 tahun`.

The formula source, creatinine assay, P/T/I eligibility, and intended clinical
use require specialist review before release or clinical use.
