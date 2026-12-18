# TVC mobile design standard (tvc_core 0.5.0, TVC-78)

This standard is for phones only. It is built from 12 top-rated apps and from Material 3 and
Apple's Human Interface Guidelines (research: vault `30 Resources/Mobile Design Standard/research.md`),
**not** from the website. Only three rules are shared with the web:

- **Readable type.** Every text style is 16 sp or larger (body is `bodyLarge`). Secondary metadata is quieter through colour (`onSurfaceVariant`), never a smaller size.
  Text meets WCAG AA contrast and every screen reflows at 200% text.
- **One accent per product.** The only other colours are status colours: green for positive or done, orange/amber for warning, red for error. Status colour always comes with an icon or word, never alone.
- **Honest content.** No fake numbers, testimonials or "trusted by" claims in shipped screens.

Everything below lives in `packages/tvc_core` and is exported from `package:tvc_core/tvc_core.dart`.

## Tokens

| Token | Value | Where |
|---|---|---|
| Type | Inter (body/UI) + Plus Jakarta Sans (display), bundled, OFL. All 15 `TextTheme` slots are 16 sp or larger. | `theme/typography.dart` |
| Spacing | 4 dp grid (`xs 4, sm 8, md 12, lg 16, xl 24, xxl 32, xxxl 48`), screen gutter 20 dp | `context.tvc` |
| Touch | minimum target 48 dp; primary button 56 dp, compact button 48 dp | `TvcMobile` |
| Layout | nav bar 80 dp, list rows 56 / 72 dp, design width 390 dp, max content width 600 dp (tablets centre) | `TvcMobile` |
| Radius | small 10, medium 16, cards 24, sheets 32 (top corners), pills fully rounded | `TvcTokens` |
| Elevation | shadows in light mode only; dark mode separates layers with surface tone steps | theme |
| Motion | press 100 ms, scale 0.97 · micro 150 · standard 250 · enter 350 · exit 200 · celebrate 600 (one-off, never looped) · stagger 40 ms (max 6 items) | `TvcMotion` |
| Curves | M3 emphasized decelerate (enter), emphasized accelerate (exit), standard, and one `settle` overshoot | `TvcMotion` |
| Reduced motion | `TvcMotion.of(context, d)` returns zero when the OS asks; the skeleton turns solid | `tvcReduceMotion` |

### Haptic map (meaning, not strength)

| `TvcHaptic` | Use it for |
|---|---|
| `selection` | tab change, toggle, stepper tick, picker detent |
| `light` | primary button press |
| `medium` | commit: saved, added, swipe action crossed its threshold |
| `heavy` | confirming something destructive |
| `success` | goal reached, payment done, settled up |
| `warning` | validation error, action refused |

Every app exposes one "Vibration" switch in Settings (`TvcHaptics.enabled`).

## Widgets

| Need | Widget |
|---|---|
| App frame | `TvcAppShell` (bottom bar + optional raised centre action, `TvcDestination`, `TvcCentreAction`) |
| Buttons | `TvcButton` (`TvcButtonKind` primary, tonal, outline, ghost, destructive; loading state; haptic built in), `TvcPressable` for custom tappables |
| Lists | `TvcRowGroup` + `TvcListRow` (leading, two-line, trailing, swipe actions via `TvcRowAction`). A wide trailing item moves under the title from 150% text. |
| Numbers | `TvcHeroNumber` (the one big number per screen), `TvcStatTile` / `TvcStatRow` (stacks from 150% text), `TvcProgressRing` |
| Inputs | `TvcTextField` (label always visible, error below, never placeholder-only) |
| Sheets | `TvcPagedSheet.show` with `TvcSheetPage`s (multi-page bottom sheet on `wolt_modal_sheet`; dialog on tablets) |
| States | `TvcSkeleton` (the real layout in bones, via `skeletonizer`), `TvcEmptyState`, `TvcErrorState`. Spinners only inside buttons. |
| Card to detail | `TvcOpen` (container transform from `animations`) |
| Pinned action | `TvcBottomActionBar`; `TvcFillScroll` for menus that must scroll instead of overflowing |
| Onboarding | `TvcOnboardingGate` / `TvcOnboarding`, at most 3 pages, skippable, real product artwork in `illustration` |
| Paywall | `TvcPaywall` + `TvcPlan` (store-agnostic UI; `in_app_purchase` underneath) |

## Rules every screen follows

1. **Thumb first.** Primary actions sit in the bottom third: nav bar, centre action, FAB or pinned bar. The top bar has the title and at most two icons.
2. **One hero per screen.** One big number or one big image, then lists. No dashboards of equal tiles.
3. **Four states.** Content, loading (skeleton), empty (says what to do next, one button) and error (plain words, one way out, never raw exception text).
4. **Sheets over pages** for short tasks (add, filter, confirm). Pages for things you browse.
5. **Native motion.** Keep the platform page transitions (predictive back on Android, slide on iOS). Never use a custom fade for whole pages.
6. **Dark mode is designed, not inverted.** Every palette ships light and dark. Games may be dark-only.
7. **Accessibility.** Semantics labels on icon-only buttons, 48 dp targets, 200% text without clipping, TalkBack/VoiceOver order matching the visual order.

## Proof

- `packages/tvc_core/test/mobile_test.dart`: behaviour tests and goldens for every widget, in light, dark and 200% text.
- `packages/tvc_core/example`: the gallery app (`flutter run` in that folder). Tabs are Widgets, States, Theme and Apps (the 7 redesign specs).
- Per-app redesign specs with before/after: [`docs/tvc-78-app-specs.md`](tvc-78-app-specs.md).
