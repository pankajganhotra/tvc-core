# Changelog

## 0.6.0 (TVC-292): feedback and form helpers

- `TvcFeedback.done/failed/run` snack bars, `tvcFriendlyError`, `TvcForm` + `TvcFormField` + `TvcRules`; `TvcTextField.focusNode`.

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
