# ADR 002: Shared design system in tvc_core

Status: proposed (TVCA-62 / TVCA-69, parent TVCA-55). Date: 2026-11-30, revised 2026-12-01 with the Lifafa design system (TVCA-60) and the web mirror (TVCA-61). Source spec: vault `00 Inbox/PlateWise UI research (TVCA-55)/PlateWise design system v1.md` (Pixel, TVCA-59). Colour/type/spacing values are defined there and are not repeated here; this ADR fixes the API, file layout and the open items.

## Context
`tvc_core` (packages/tvc_core, v0.3.0) has `tvcTheme(Color seed, {brightness})`, which is only `ThemeData(colorSchemeSeed:)`. PlateWise calls it with `#2E7D5B`. `TvcOnboarding` (TVCA-49) reads `Theme.of(context).colorScheme` and `textTheme` only. Lifafa does not use `tvcTheme`: it has its own `lifafaTheme()` (paper/ink/sindoor red, serif headlines, radius 12-14) in `lifafa/app/lib/ui/theme.dart`.

## Decisions

### 1. Theme API
- New `TvcPalette` (immutable class, const): the 13 colour roles of design-system section 2 for **one brightness** (`primary ... error`, plus `positive`, `info`). Two ready constants: `TvcPalette.freshLight`, `TvcPalette.freshDark` (the PlateWise values). Apps may define their own (Lifafa: `lifafaLight` in the Lifafa app, from its existing constants).
- `ThemeData tvcTheme(TvcPalette p, {TvcTokens? tokens})`. Brightness comes from the palette, so the signature loses `brightness`. Builds an explicit `ColorScheme` (not `fromSeed`), the text theme, component themes and `extensions: [tokens ?? TvcTokens.base]`.
- **Back-compat:** keep `tvcSeedTheme(Color seed, {brightness})` as the old behaviour for one minor version and mark `@Deprecated`. `tvcTheme` is renamed in the new signature, so the old call sites (PlateWise `app.dart`) break loudly rather than silently changing look; the PlateWise migration is in the same PR train.
- `TvcTokens extends ThemeExtension<TvcTokens>` with `copyWith`/`lerp`: spacing (`xs..xxxl`, gutter 20), radii (`sm 10, md 16, lg 24, xl 32, pill 999`), `cardShadow`/`sheetShadow` (empty list in dark), motion (`fast/base/slow` durations, `enter/exit/emphasized` curves), semantic colours `positive`, `info`. App-specific colours (PlateWise macro colours) are **not** in `TvcTokens`; they go in a PlateWise-owned `ThemeExtension` (`PwMacroColors`) so tvc_core never learns about food. Access helper: `context.tvc` (extension on BuildContext returning `TvcTokens`, throws a clear assert if missing).
- Component themes (all in `theme/component_themes.dart`, derived from palette + tokens): Filled/Tonal/Outlined/Text buttons, Chip, InputDecoration, BottomSheet, Card, NavigationBar, Dialog, SnackBar. Use `material_ui` as today (do not add `package:flutter/material.dart`).
- Over-target rule: `TvcTokens` exposes no "over" colour; widgets use `scheme.secondary`. Error red stays for real errors.

### 2. Type and fonts (open item: font bundling)
- **Bundle the fonts as assets inside tvc_core** (Plus Jakarta Sans 600/700/800, Inter 400/500/600; OFL, files and licence in `packages/tvc_core/fonts/`), declared in tvc_core `pubspec.yaml` under `flutter: fonts:` with `package: tvc_core` usage. No `google_fonts` dependency: it needs runtime fetch or per-app asset wiring, and it breaks offline and web-CSP. Cost: ~600 KB of assets across the apps; accepted. Use variable-font files only if the combined size is smaller; otherwise static weights.
- `TvcTypography.textTheme(Brightness)` builds the 9 slots of design-system section 3 with `fontFamilyFallback: ['Roboto']` and `FontFeature.tabularFigures()` on every style that can show numbers. No fixed-height text containers.
- Lifafa keeps its serif headlines by overriding two slots in its own theme (see section 6).

### 3. Widgets in tvc_core (`lib/src/ui/`, exported from `tvc_core.dart`)
| Widget | API sketch | Notes |
|---|---|---|
| `TvcCard` | `child, padding?, onTap?, hero=false` | radius lg (xl if hero), 1px outlineVariant border, `cardShadow`; padding 16/20 |
| `TvcSectionHeader` | `title, trailing?` | titleLarge |
| `TvcSheet` | `static Future<T?> show<T>(context, {title?, builder})` | xl top radius, handle, max 90% height, safe area, scrim 40% |
| `TvcProgressRing` | `value, target, label, unit, size=200, stroke=16, semanticsLabel` | animates 0 to value on first build; over target = full ring in secondary, centre text supplied by caller (`centre:` slot) so it holds no kcal logic; honours `disableAnimations` |
| `TvcStatTile` | `label, value, unit?, icon?` | tabular numerals |
| `TvcPillButton` | `label, onPressed, tonal=false, icon?` | 52h, press scale 0.98 |
| `TvcEmptyState` | `illustration (Widget), title, body, ctaLabel?, onCta?` | takes the illustration as a widget; tvc_core ships no art |
| `TvcBottomBar` | `destinations (List<TvcDestination>), selected, onSelected, centre: TvcCentreAction?` | see section 4 |
PlateWise-only (stay in `platewise/app/lib/ui/kit`): `MacroBar`, `MealCard`, `FoodRow`, `PortionChips`, `CalorieRing` (a `TvcProgressRing` wrapper), fl_chart styling.

### 4. Open item: `TvcBottomBar` centre action
In tvc_core, with the centre action **optional** (`centre == null` renders a plain NavigationBar). Reason: Lifafa and Settle Up will need a bottom bar with an add action too, and the layout/safe-area/notch maths is the part worth sharing. `TvcCentreAction {icon, tooltip (required), semanticsLabel, onPressed}`. What the action does (camera) is PlateWise's callback. Height 72 + safe area; centre button 64px raised 12px; labels always shown.

### 5. Open item: golden-test harness
- tvc_core gets `test/golden/` plus `test/support/golden_harness.dart` exposing `pumpThemed(tester, widget, {brightness, textScale})`. Each shared widget has goldens for light, dark and 200% text scale.
- Goldens use the bundled fonts (loaded via `FontLoader` in the harness) so they are stable across machines. Goldens are generated and checked on the Linux dev box only; no CI (no GitHub Actions, see HQ rules). `flutter test --update-goldens` is a deliberate step in the PR.
- Add `test/contrast_test.dart`: asserts every text/surface pair in design-system section 2 is at least 4.5:1 (3:1 for UI), for both palettes, from the palette constants. This is the "unit test" the spec asks for.
- Apps get their own screen goldens (Bolt/Probe); only the harness is shared, exported via `package:tvc_core/testing.dart` (not from the main barrel, so `flutter_test` stays a dev dependency).

### 6. Consistency with onboarding, splash and Lifafa
- `TvcOnboarding` already reads only `colorScheme` and `textTheme`, so it follows the new theme with no API change. Change in the same PR: replace the hard-coded `BorderRadius.circular(4)` and spacing literals with `context.tvc` tokens, and use `TvcPillButton` for its CTA. Behaviour and the public constructor stay as they are. The splash does the same.
- Lifafa migrates later, not in this change: define `TvcPalette lifafaLight` from its constants (paper to `surface`, card to `surfaceContainerLow`, `accent` to `primary`, `done` to `positive`), pass custom `TvcTokens` with radius `md 12 / lg 14` and its `rule` border, and override `headlineMedium/Small` to serif. This keeps its identity while sharing components. Until then `lifafaTheme()` keeps working because `TvcOnboarding` only needs a `ColorScheme`.
- Lifafa's palette is the proof that the palette and token types must not be PlateWise-specific; this is why macro colours stay out of `TvcTokens`.

### 7. Versioning and rollout (open item)
- tvc_core 0.3.0 to **0.4.0** (new API; deprecated `tvcSeedTheme`). Tag `v0.4.0`. Apps pin the tag in their `pubspec.yaml` git ref (PlateWise is on `v0.1.1` now and bumps to `v0.4.0` in its own migration PR). No app moves without its own PR and review.
- No new runtime dependencies. Fonts are assets; the contrast test uses plain Dart.

## Files to change
tvc-core, `packages/tvc_core/`:
- `pubspec.yaml` (version 0.4.0, fonts, assets), `fonts/*` (new, with OFL licences)
- `lib/src/theme.dart` (rewrite: `tvcTheme(TvcPalette)`, deprecated `tvcSeedTheme`)
- `lib/src/theme/{palette,tokens,typography,component_themes}.dart` (new)
- `lib/src/ui/{tvc_card,tvc_section_header,tvc_sheet,tvc_progress_ring,tvc_stat_tile,tvc_pill_button,tvc_empty_state,tvc_bottom_bar}.dart` (new)
- `lib/src/onboarding.dart`, splash (tokens instead of literals)
- `lib/tvc_core.dart` (exports), `lib/testing.dart` (new, harness)
- `test/contrast_test.dart`, `test/golden/*`, `test/support/golden_harness.dart`, existing `tvc_core_test.dart` and `onboarding_test.dart` (update theme calls)
platewise (separate PR, after tvc_core tag): `app/pubspec.yaml` (ref v0.4.0), `lib/ui/app.dart`, `lib/ui/kit/*` (macro colours extension, MacroBar etc.), screens per `PlateWise screen specs v1`.

## Build order for Bolt
1. Palette, tokens, typography, component themes, contrast test, harness. One PR, tag v0.4.0 after review.
2. Widgets with goldens (can be one PR). Pixel reviews the goldens.
3. Onboarding/splash token pass.
4. PlateWise migration (separate issue). Lifafa migration later.
Verify with `flutter analyze` and `flutter test` in `packages/tvc_core`.

## Consequences
- One look across apps from one palette/token set; Lifafa can keep its own identity.
- tvc_core grows a UI layer and ~600 KB of fonts. Every app that depends on it pays this, even apps that ignore the widgets.
- The `tvcTheme` signature change breaks PlateWise until it migrates; the deprecated `tvcSeedTheme` is the bridge.

## Addendum 2026-12-01: Lifafa and web

### 8. Lifafa (TVCA-60: `Lifafa_Design_System.md`, `Lifafa_Screen_Specs.md`)
- **What Lifafa shares:** `TvcPalette`/`tvcTheme`, `TvcTokens` (spacing, radii, shadows, motion), Inter body type, `TvcCard`, `TvcSheet`, `TvcPillButton`, `TvcEmptyState`, `TvcBottomBar`, the golden harness and contrast test.
- **What stays in the Lifafa app** (`lifafa/app/lib/ui/components/`): `Envelope` (5 variants), `GoalCard`, `RegisterRow`, `ShareCard`, occasion overlays, particle configs. tvc_core never learns about envelopes or occasions.
- **Motion helpers go in `TvcTokens`:** add a `spring` curve (`Cubic(0.34, 1.56, 0.64, 1)`), durations `instant 50 / fast 150 / base 250 / slow 350 / entrance 600 / entranceLong 800`, and `bool tvcReduceMotion(BuildContext)` (wraps `MediaQuery.disableAnimationsOf`). The envelope choreography itself is Lifafa code.
- **Palette decision (conflict):** Pixel's Lifafa tokens use pink `#E91E63` / orange / green on white, but the shipped app and its guest web page use warm paper `#F6EFE3`, ink `#2A1C12`, sindoor red `#9E2A2B` (`lifafa/app/lib/ui/theme.dart`, `web/app/globals.css`). The architecture works with either because the palette is data. Default: **keep the shipped paper/sindoor palette as `lifafaLight`** and add a dark variant derived from it; Pixel decides in the Lifafa PR review whether to swap to the pink palette. The app and the guest page must change together, since the guest page mirrors the same constants.
- **Type:** Inter (400/500/600) is the shared body face bundled in tvc_core; Plus Jakarta Sans is PlateWise's display face. Lifafa overrides `display*`/`headline*` with its own serif, bundled in the Lifafa app (OFL font only), not in tvc_core. `TvcTypography.textTheme(brightness, {displayFamily})` takes that parameter.
- **Not in the first release:** particle systems and occasion overlays (Lifafa-only, after the Event screen ships). Pixel's doc names the shared package `lifafa_core`; we do **not** create it, the Lifafa components live in the app.
- Pixel's Bolt breakdown reuses TVCA-61..65, which are now other issues; the real sub-issues are listed in the rollout below.

### 9. Web mirror (tvc-site)
- tvc-site already has its tokens (TVCA-71, merged): `--bg, --surface, --surface-2, --line, --ink, --muted, --faint, --accent, --accent-ink, --accent-text`, type steps and spacing in `.live` of `src/app/globals.css`. The web is cobalt-on-dark and the apps are not, so **values are not shared, names and roles are.**
- Mapping (Flutter -> CSS): `scheme.surface -> --bg`, `surfaceContainerLow -> --surface`, `surfaceContainerHigh -> --surface-2`, `outlineVariant -> --line`, `onSurface -> --ink`, `onSurfaceVariant -> --muted`, `primary -> --accent`, `onPrimary -> --accent-ink`; `TvcTokens.radii.lg -> card radius`; motion durations/curves -> `--ease-*`/`--dur-*`.
- **No codegen, no shared JSON.** Three consumers with different values do not justify a build step. The mapping above lives in this ADR; a contrast check runs on each side (Dart `contrast_test`, PR-stated ratios on the web).
- Lifafa's guest page (`lifafa/web/app/globals.css`) keeps mirroring `lifafaLight` by hand; the Lifafa PR that touches the palette must touch both.

### 10. Rollout status and order (replaces section "Build order for Bolt")
Already shipped before this ADR, app-only: tvc-site tokens and page PRs (TVCA-71..77, merged), PlateWise Today/Progress/Onboarding PRs (TVCA-65/67/68, built on app-local tokens). The remaining work:
1. **tvc_core 0.4.0** (new Bolt issue): palette, tokens, typography, component themes, fonts, widgets, harness, contrast test, onboarding token pass. Tag `v0.4.0` after Lens review and Pixel sign-off on the goldens. Two PRs are fine (theme layer, then widgets).
2. **PlateWise re-base** onto tvc_core 0.4.0 (swap app-local tokens for `tvcTheme`/`TvcTokens`, then Log screen TVCA-66 which needs `TvcBottomBar`). One small PR per screen.
3. **Lifafa** (new Bolt issues): theme migration PR (`lifafaLight/Dark`, own tokens, serif override), then Event, Register, Share, guest page PRs.
4. **Web:** nothing structural; add the mapping table to the tvc-site README when TVCA-76 settles.
Each PR: analyze/tests/build green, before/after screenshots, Lens review, Pixel sign-off. Gate ships to Play internal only; the site goes by branch/PR.
