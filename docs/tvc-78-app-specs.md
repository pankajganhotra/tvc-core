# App redesign specs at 390 dp (TVC-78 → shipped by TVC-79)

Each spec is one real Flutter screen built only from tvc_core 0.5.0 widgets
(`packages/tvc_core/example/lib/specs/specs.dart`). It is rendered by golden tests in light,
dark and 200% text (`example/test/specs/`), so the spec and the code cannot drift apart.
Names and amounts in the specs are mock-up content for the design, not live data.

The "before" shots are the live web builds at 390×844, taken on 18 Dec 2026. Kafila Run has no
web build, and OpenPace and KYC Track are not built yet.

**What every "before" gets wrong.** Settle Up, PlateWise and Lifafa all open on the same
template onboarding: a big coloured circle with an icon, centred text and Next/Skip. It says
nothing about the product and delays the first useful screen. Only the accent colour changes,
so the three apps look like one app in different paint.

**Shared changes for TVC-79.**
- Onboarding: at most 3 pages with real product artwork, or none. Utility apps (Settle Up,
  PlateWise, KYC Track) open straight on the home screen with a useful empty state.
- Wrap each app in `TvcAppShell`. Haptics follow the map in `docs/mobile-standard.md`, with a
  "Vibration" switch in Settings.
- Every list screen gets `TvcSkeleton`, `TvcEmptyState` and `TvcErrorState`.
- Each app keeps exactly one accent (`example/lib/palettes.dart`), in light and dark.

---

## 1. Settle Up (home) · dark first
![Settle Up](screenshots/tvc-78/settle-up.png)
- **Hero:** "Overall, you are owed ₹4,180" with the change since Monday. The answer to "where do I stand" is the first thing on screen.
- **Quick actions** under the hero: Add expense, Settle up, New group (48 dp round targets).
- **Groups** and **Friends** as `TvcRowGroup`s. Amounts are right-aligned and coloured only by direction (owed/owe). Settled groups show a check, not ₹0.
- **Shell:** Home · Groups · (+ Add expense) · Friends · Activity. The add-expense sheet is a `TvcPagedSheet` (amount → split → confirm), and saving plays the `success` haptic.

## 2. PlateWise (Today) · light first
![PlateWise](screenshots/tvc-78/platewise.png)
- **Hero:** a `TvcProgressRing` with "1420 kcal left today". Macros sit in a `TvcStatRow` that stacks at large text.
- **Meals** list with time and kcal. TVC-79 adds swipe to edit or delete (`TvcRowAction`).
- **Shell:** Today · (camera: snap a plate) · Progress. The camera is the raised centre action because it is the product.

## 3. Shagun Lifafa (wishlist) · light first
![Lifafa](screenshots/tvc-78/lifafa.png)
- **Hero:** "Shagun received ₹38,500", with guest count and wedding date.
- **Wishlist** cards: an icon, the title and a progress bar showing "₹21,000 of ₹60,000". There's no percentage, because people think in rupees.
- **Pinned bar:** "Share wishlist" (primary) with a quiet "Add a goal" above it.

## 4. Kafila Run (game menu) · dark only
![Kafila Run](screenshots/tvc-78/kafila-run.png)
- The title and the one-line rule ("Swipe to switch lanes") come first. The best run is the hero number.
- **Missions card** with progress (640/1,000) and done ticks. It gives a reason for one more run.
- **Play** sits as a full-width 56 dp button at thumb height. `TvcFillScroll` keeps the screen usable at 200% text.

## 5. Brick Blocker (game menu) · dark only
![Brick Blocker](screenshots/tvc-78/brickblocker.png)
- The high score is the hero, then a level grid with stars. Locked levels show a lock and empty stars.
- The current level has the accent ring. "Continue level 4" is pinned at thumb height.
- The sound toggle is top right. Haptics: `selection` on level tap, `medium` on brick break, `success` on level clear.

## 6. OpenPace (home) · light first
![OpenPace](screenshots/tvc-78/openpace.png)
- **Hero:** "This week 23.4 km" with the change on last week, then a 7-day bar chart (one accent, no gridlines). TVC-79 builds it with `fl_chart`.
- **Recent runs** as two-line rows: distance and pace in tabular numbers.
- **Shell:** Home · (Start run) · You. Start run is the raised centre action.

## 7. KYC Track (clients) · light first
![KYC Track](screenshots/tvc-78/kyc-track.png)
- A `TvcStatRow` of Pending / Expiring / Verified, a search bar (name or PAN), then **Needs action** above **Done**.
- Status chips pair an icon with a word, so they never rely on colour alone. Swipe a row to "Remind".
- The "Add client" FAB is at bottom right. At 200% text the chips move under the name and the stats stack.

---

**Accessibility check for every spec.** Each spec has a 200% text golden that must render
without overflow (the test fails on any RenderFlex overflow). Targets are 48 dp or larger, and
body text is 16 sp or larger.
