# Changelog

## Unreleased (TVC-297): direction 1, Ledger & Larder

- `LedgerLarder.direction` (`TvcDirection`): 20 palette roles light + dark, Fraunces (variable, OFL) over Inter, flat paper elevation.
- `TvcShape` ("folio" cards: top 22, bottom 8; media bleeds in), `TvcSignatureMotion.inkSettle` (480 ms, easeOutQuart; skipped with reduced motion).
- Widgets: `TvcFolioCard`, `TvcReceiptDivider`, `TvcInkAmount`, `TvcHeroHeader`, `TvcCardStack`, `TvcPermissionPrimer`, `TvcMoney.inr`.
- Gallery: "Looks" tab with 3 money and 3 food screens, an empty and an error state; goldens in `example/test/ledger/goldens`.
- Labels are 16 px, not the spec's 14 px: library floor (owner readable-type rule).

## 0.5.0 (TVC-78): mobile design standard

Phone-first standard, documented in `docs/mobile-standard.md`.

- Tokens: `TvcMobile` (48 dp targets, 56 dp primary buttons, 80 dp nav bar, row heights),
  `TvcMotion` (durations, M3 emphasized curves, reduced motion), `TvcHaptics` with a
  meaning-based `TvcHaptic` map and one on/off switch.
- Widgets: `TvcAppShell`, `TvcButton`, `TvcPressable`, `TvcListRow` / `TvcRowGroup`
  (swipe actions, reflow at large text), `TvcTextField`, `TvcPagedSheet`, `TvcSkeleton`,
  `TvcErrorState`, `TvcHeroNumber`, `TvcStatRow`, `TvcOpen`, `TvcBottomActionBar`,
  `TvcFillScroll`, `TvcPaywall`.
- Theme: FAB, nav bar and button themes follow the standard. The bundled Inter and Plus Jakarta
  Sans are newer builds that include the ₹ sign (it fell back to a system font before).
- New dependencies: `animations`, `wolt_modal_sheet`, `flutter_slidable`, `skeletonizer`
  (all BSD-3 or MIT).
- Golden harness renders real shadows (flutter_test draws them as black outlines by default).
- Gallery app in `example/` with the 7 per-app redesign specs at 390 dp.
