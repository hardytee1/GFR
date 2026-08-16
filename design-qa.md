# Warm Editorial Redesign — Design QA

## Comparison target

- Source visual truth, Light: `/Users/hardytee/.codex/generated_images/019fdf85-c3f7-7733-a6c1-2e7967b67b3c/exec-2334952d-ca59-4d2a-9eac-69dfb88a728f.png`
- Source visual truth, Dark: `/Users/hardytee/.codex/generated_images/019fdf85-c3f7-7733-a6c1-2e7967b67b3c/exec-1ecd2317-4129-4259-9dae-33ef6b2b0176.png`
- Final implementation, Light: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-light-final-top.png`
- Final implementation, Dark: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-dark-final-top.png`
- State: deterministic `-sample-calculation` data — Infant, 11 months, 68 cm, creatinine 0.35, e-LFG `87,43`, comparison `84,00–108,40`.

## Viewport and normalization

- Source pixels: `852 × 1846` in both appearances. The generated reference has no declared device density and intentionally omits system status/navigation chrome.
- Implementation pixels: `1206 × 2622`, native iPhone 17 Pro viewport `402 × 874 pt` at `3×` density, iOS 26.5.
- Native equivalent: CSS size is not applicable to this SwiftUI app; the rendered viewport is measured in UIKit points.
- For full-view comparison, each source was scaled by `1.41549×` to `1206 × 2612`, centered vertically by 5 pixels in a `1206 × 2622` half. The implementation half stayed at native density. The combined evidence is `2412 × 2622`:
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/comparison-light-full-normalized.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/comparison-dark-full-normalized.png`
- The source/implementation difference in above-the-fold content is caused primarily by the implementation's required platform-owned status and navigation regions. It was classified as expected native chrome rather than app-content drift.

## Full-view comparison evidence

- Light and dark combined comparisons confirm the same content order, editorial serif hierarchy, warm canvas/surface relationship, amber method note, aubergine accent, segmented selection model, direct-entry rows, dominant rounded result, comparison range, and details affordance.
- Intentional plan adaptations remain visible and correct: no chevrons on editable rows, no unsupported `1–12 bulan` eligibility caption, native segmented-control geometry, opaque tonal cards, and no diagnostic/status coloring.
- The result card extends below the first iPhone viewport because native status/navigation chrome is present and every result action retains a practical HIG tap target. The complete card is visible after one scroll and fits without clipping.

## Focused region comparison evidence

- Result typography, unit attachment, reference copy, dividers, accent link, corner treatment, and surface contrast were compared at readable scale in the same inputs:
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/comparison-light-result-focus.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/comparison-dark-result-focus.png`
- Supporting implementation captures:
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-light-final-lower.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-dark-final-lower.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-light-final-details.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-dark-final-details.png`

## Required fidelity surfaces

- Fonts and typography: system serif is used for scalable editorial headings, SF Pro/native control typography for inputs, and scaled SF Rounded monospaced digits for numerical results. Weights, hierarchy, wrapping, and localized decimal punctuation remain coherent in both appearances. No truncation remains in the AX5 evidence.
- Spacing and layout rhythm: 16-point screen gutters, 20-point card padding, continuous 24-point corners, semantic separators, 16-point inter-card spacing, and the 640-point iPad cap are implemented. The narrow iPhone scroll remains vertical-only; iPad content is centered and the complete result fits in one viewport.
- Colors and tokens: regular Light/Dark values exactly match the plan. Every token also has Increased Contrast light/dark variants. Contrast checks include secondary/canvas `4.82:1` Light and `8.43:1` Dark, on-accent/accent `6.95:1` Light and `7.90:1` Dark, and primary/control `14.75:1` Light and `12.93:1` Dark.
- Image quality and assets: neither source contains product imagery, logos, or custom illustration assets. All visible icons use native SF Symbols at device resolution; there are no raster substitutes, emoji, handcrafted SVGs, or placeholder art.
- Copy and content: Indonesian workbook terminology, units, mandatory clinical warning, exact result formatting, all detail labels, correction note, limitations, and privacy statement are preserved. The only omitted reference copy is the explicitly unsupported age-range caption.
- Icons and affordances: information, warning, validation, function, chevron, and navigation icons are native and aligned. Selected segments use fill, contrasting text, weight/native selected state, and accessibility traits rather than color alone.
- Accessibility and responsiveness: AX5 plus Increased Contrast, Default text on iPhone, iPad mini, light/dark, and Reduce Motion interaction flows were exercised. Stable identifiers, labels, values, hints, header traits, native keyboard behavior, and 44-point-or-larger interaction regions are present.

## Additional state evidence

- iPad Light: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-ipad-light-top.png`
- AX5 + Increased Contrast, top/middle/result/details:
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-ax5-contrast-final-top.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-ax5-contrast-final-lower.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-ax5-contrast-final-bottom.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-ax5-contrast-final-details.png`
- Required-sex Light/Dark:
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-light-sex-required-lower.png`
  - `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-dark-sex-required-lower.png`
- Grayscale verification: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-light-final-grayscale.png`; selected segments remain distinguishable by luminance, fill, text contrast, and native selected traits.
- Focused numeric entry with the semantic keyboard-dismiss bar: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/design-qa/implementation-keyboard-accessory.png`

## Findings

- No actionable P0, P1, or P2 findings remain.
- P3 / expected platform variance: the native iOS status/navigation region and 48-point details target make the first iPhone viewport denser than the chrome-free reference. This preserves HIG behavior and does not hide content or impede the task.

## Comparison history

1. Initial visual pass
   - Earlier P2: native segmented selections inherited a pale system fill instead of the specified aubergine/light-lavender pair.
   - Fix: configured `UISegmentedControl` with semantic ControlSurface, AccentColor, TextPrimary, and OnAccent assets while retaining native selected semantics.
   - Post-fix evidence: final full-view light/dark comparisons above.
2. Scrolled-state pass
   - Earlier P2: forcing a transparent navigation background let scrolled headings show faintly beneath system chrome.
   - Fix: use an opaque semantic Canvas toolbar background while preserving the native iOS 26 information control.
   - Post-fix evidence: `implementation-light-final-lower.png` and `implementation-dark-final-lower.png`.
3. AX5 + Increased Contrast pass
   - Earlier P1: the scaling warning symbol collided with the method title.
   - Earlier P1: the fixed-width age field rendered its value as an ellipsis.
   - Fix: keep the redundant decorative warning symbol at a stable 20-point size and expand age/measurement field widths for accessibility categories.
   - Post-fix evidence: the four `implementation-ax5-contrast-final-*.png` captures above show no overlap and a visible age value of `11`.
4. Keyboard-entry pass
   - Earlier P2: SwiftUI's keyboard `ToolbarItemGroup` emitted an `Invalid frame dimension (negative or non-finite)` runtime warning whenever a numeric field gained focus.
   - Fix: replaced the warning-producing toolbar placement with a semantic `safeAreaInset` dismiss bar that remains directly above the keyboard, preserves the 44-point target, and keeps the same `Selesai` action.
   - Post-fix evidence: `implementation-keyboard-accessory.png`; the invalid-input and keyboard-dismiss UI tests pass with no runtime-warning nodes.
5. Final pass
   - Reopened the normalized light/dark full comparisons and focused result comparisons after all fixes. No actionable P0/P1/P2 differences remain.

## Implementation checklist

- [x] Light and dark follow the device automatically.
- [x] Increased Contrast renditions and card outlines render.
- [x] Result, comparison, details navigation, info sheet, required-sex, invalid input, and keyboard dismissal work.
- [x] AX5 fields remain readable without overlap or horizontal scrolling.
- [x] iPad content respects the 640-point cap.
- [x] All critical copy and calculation presentation are preserved.

## Numeric-entry refinement — 2026-08-08

- Goal: make Age, Height, and Serum Creatinine faster to enter without changing calculation behavior or the warm editorial direction.
- Implemented a persistent tonal field shell, a 2-point accent focus outline, and an active-only 44-point clear control for each numeric field.
- Added a semantic Previous / Next / Done keyboard bar. Focus follows Age → Height → Creatinine while the numeric keyboard remains available; boundary navigation stays visible and disabled.
- Validation is now field-typed. Invalid nonempty values remain quiet while their field is active, then appear beside that field and are announced once after blur, Next, interactive dismissal, or Done. Empty required values remain non-errors.
- Added explicit focus-aware scrolling so the active field remains visible above the keyboard controls, including AX5. Reduce Motion removes the scroll animation.
- Visual evidence:
  - Resting Light: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/03-refined-resting-final.png`
  - Focused Light: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/04-refined-height-focused.png`
  - Focused Dark: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/05-refined-height-focused-dark.png`
  - Narrow iPhone final: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/07-refined-narrow-final.png`
  - AX5 + Increased Contrast final: `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/11-refined-ax5-focused-final.png`
- Iterations closed:
  1. P1: `mg/dL` wrapped on the narrow iPhone. Reduced adaptive-row spacing and kept unit tokens on one line.
  2. P1: the AX5 keyboard bar grew too tall and obscured the focused row. Capped accessory typography, retained icon-only field navigation at accessibility sizes, and added focus-aware scrolling.
  3. P1: the AX5 clear symbol scaled beyond its target and overlapped the unit. Fixed the decorative symbol size while preserving its 44-point button target.
  4. P2: validation could be suppressed by another incomplete field or required sex. Nonempty numeric values now validate independently before completeness and sex gates.
- Automated result: 44/44 Xcode tests passed (26 domain, 10 ViewModel, 8 UI), with zero build warnings, zero failures, and zero runtime-warning nodes. Swift Package tests passed 26/26. The generic Release simulator build passed with deployment target and product minimum OS `17.0`.
- Environment limit: the installed simulator runtimes are newer than iOS 17, so an actual iOS 17 runtime/device check remains external.
- Centered-display refinement: numeric values and `0` placeholders now rest in the visual center of their field shells, including while an empty field has focus. Once typing begins, the value shifts toward the clear control so editing remains unobstructed. Verified in `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/12-centered-resting-light.png`; the affected input UI smoke tests pass.
- Main-page simplification: removed the visible `Catatan metode` block from the calculator. The required disclosure remains the first section of `Tentang kalkulator ini`; UI coverage verifies it is absent on the main page and present in the information sheet.
- Header alignment: raised `e-LFG Pediatrik` into a single responsive header row with the information button, preserving a 44-point button target and full editorial title. Verified in `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/13-aligned-header-light.png`; initial, information-sheet, and details-navigation UI tests pass.
- Dynamic header: the title and information button now fade together only as they exit through the top edge, and return when scrolling back. This uses the native interactive iOS 17 scroll transition, preserves VoiceOver navigation, and falls back to ordinary scrolling/clipping when Reduce Transparency is enabled. The dedicated scroll-away/return UI test passes with a warning-free build.
- Default patient group: `(P)reterm` is now selected on first launch, giving the required P/T/I/A control an immediate filled-state affordance while keeping the full workbook term visible below it. Empty measurements still produce no result or validation error. Verified in `/Users/hardytee/Developer/RandomProject/GFR/artifacts/input-audit/14-default-preterm-light.png`; the complete 46-test Xcode suite passes.

final result: passed
