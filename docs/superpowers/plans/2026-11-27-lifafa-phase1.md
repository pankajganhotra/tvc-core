# Shagun Lifafa Phase 1 (Wishlist & Register) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A couple creates a wedding or housewarming wishlist in the Android app and shares a link; guests open it on any phone, give shagun by UPI straight to the couple, and the couple confirms each gift into a private register — live on Play internal testing and `lifafa.thevibecoder.co.in`.

> **Updated 27 Nov 2026 — no server:** Tasks 3 and 8 shrink. There is no `pledge`, `claim`, `onContributionWrite` or rate limiting; the app sums its own register into each goal and writes `publicSnapshots/<code>` (rules: owner only, whitelisted fields). The guest page's "I've paid" became a plain Done link to the thank-you page, and the guest's name goes into the UPI note. Push notifications for gifts are dropped. Built so far: `pankajganhotra/lifafa` (rules + tests, reference logic, guest page with 11 e2e tests), Firebase project `tvc-lifafa` with Firestore in asia-south1 and rules deployed.

**Architecture:** One repo, three parts. `app/` is the couple's Flutter app (Riverpod, Firestore with offline persistence). `functions/` holds Cloud Functions (TypeScript) that own every write a guest can trigger and maintain the public snapshot and goal totals. `web/` is the guest page (Next.js on Vercel, server-rendered from `publicSnapshots`, plain `upi://` links, no client framework state beyond the form). Money never passes through any of it.

**Tech Stack:** Flutter stable / Dart 3, flutter_riverpod 2, cloud_firestore, firebase_auth + google_sign_in, firebase_messaging, share_plus, qr_flutter, url_launcher, pdf + printing; Firebase Functions v2 (Node 24, TypeScript), firebase-admin, zod; Next.js 16 (App Router) + Tailwind 4 on Vercel; Vitest, firebase-functions-test, Firestore emulator, flutter_test, Playwright for the guest page.

**Spec:** `docs/superpowers/specs/2026-11-27-lifafa-design.md`

## Global Constraints

- Repo: `~/Projects/lifafa` (new, GitHub `pankajganhotra/lifafa`, private). Folders `app/`, `functions/`, `web/`.
- applicationId `in.co.thevibecoder.lifafa`; display name `Shagun Lifafa`; minSdk 26; targetSdk 35.
- Guest page origin `https://lifafa.thevibecoder.co.in`; share URL `https://lifafa.thevibecoder.co.in/<shareCode>`.
- Amounts are integer **paise** everywhere (`int` / `number`), formatted in Indian grouping (₹1,10,000).
- Pledge bounds ₹1–₹5,00,000; message ≤ 280 chars; goal title ≤ 40 chars; 1–6 goals per event; target ₹5,000–₹50,00,000.
- Amount chips on the guest page: ₹501, ₹1,100, ₹2,100, ₹5,100, then Custom.
- Share codes: 9 chars from Crockford base32, random, unique (retry on collision).
- Public data (`publicSnapshots/*`) never contains a guest name, phone, message or any amount; only `pctFunded` per goal (0–100, integer, capped at 100).
- UPI link: `upi://pay?pa=<vpa>&pn=<payeeName>&am=<rupees with 2 decimals>&tn=<note ≤ 50 chars>&cu=INR`.
- Event types: wedding, reception, housewarming, baby_shower, birthday.
- No paywall, ads or analytics SDK in Phase 1. Crash reporting off until the privacy record says otherwise.
- Every release goes to Play Internal testing first (`./tvc release lifafa … --track internal`).
- Commits as `Pankaj Ganhotra <pankajganhotra021@gmail.com>`.

## Review Focus

1. **Wrong UPI ID** — a typo sends real money to a stranger: the share button stays disabled until the ₹1 self-test is marked done, and the guest's UPI app shows the payee name — tested in Task 4 and Task 9.
2. **Private amounts leaking** — any path that writes a guest name or amount into `publicSnapshots` or exposes `contributions` to a non-owner: rules tests in Task 2, snapshot test in Task 3.
3. **Double counting** — a contribution confirmed twice, or confirmed then rejected, must leave `confirmedPaise` exact: transactional updates tested in Task 3.
4. **Pledge spam** — a script hitting `pledge` with one share code: rate limit (5/min per IP per code, 200/day per code) tested in Task 3.
5. **Venue network** — the couple opens the register with no signal at the gift table: Firestore offline cache, cash entries queued and synced, tested in Task 7.

---

## File Structure

```
lifafa/
  functions/
    src/index.ts                exports pledge, claim, onContributionWrite, onGoalWrite, deleteAccount
    src/money.ts                paise parsing/formatting, bounds
    src/shareCode.ts            Crockford base32 generator + uniqueness
    src/snapshot.ts             builds publicSnapshots doc from event + goals
    src/pledge.ts               validated, rate-limited pledge write
    src/rateLimit.ts            fixed-window counters in Firestore
    test/*.test.ts              Vitest + emulator
  firestore.rules               owner/co-host access; no client writes to contributions or snapshots
  firestore.indexes.json
  app/
    lib/main.dart               ProviderScope, Firebase init, offline persistence
    lib/domain/money.dart       paise <-> display, Indian grouping
    lib/domain/upi.dart         VPA validation, upi:// link builder
    lib/data/events_repo.dart   events + goals CRUD
    lib/data/register_repo.dart contributions stream, confirm/reject, cash entry
    lib/ui/onboarding/          sign-in
    lib/ui/event_editor/        event, goals, UPI setup + self-test
    lib/ui/share/               link, WhatsApp text, QR card image
    lib/ui/register/            list, filters, confirm with undo, export
    test/                       unit + widget tests
  web/
    app/[code]/page.tsx         guest wishlist (server component)
    app/[code]/give/route.ts    POST → functions pledge
    app/[code]/thanks/page.tsx  thank-you state
    lib/snapshot.ts             fetch publicSnapshots/<code> (admin SDK, cached 30 s)
    lib/upi.ts                  same link rules as the app
    e2e/guest.spec.ts           Playwright
```

---

### Task 1: Repo, Firebase project and CI skeleton

- [ ] Create `~/Projects/lifafa` with the three folders, root README, `.gitignore`, GitHub repo `pankajganhotra/lifafa` (private).
- [ ] Firebase project `tvc-lifafa` (Auth: Google; Firestore in `asia-south1`; FCM). Record IDs in `apps-infra/apps/lifafa/app.json` (`repo`) and commit there.
- [ ] GitHub Actions: `functions` (npm ci, lint, vitest with emulator), `app` (flutter analyze, flutter test), `web` (pnpm lint, typecheck, build, Playwright against a seeded emulator).
- [ ] Run all three jobs green on an empty scaffold. Commit.

### Task 2: Firestore rules

- [ ] Write rules tests first (`functions/test/rules.test.ts`, `@firebase/rules-unit-testing`): owner reads/writes own event and goals; co-host reads, writes goals, cannot change `vpa`; stranger reads nothing under `events/*`; nobody (even owner) writes `contributions` status fields except via the confirm/reject callable; nobody client-side writes `publicSnapshots`; anyone reads `publicSnapshots/<code>`.
- [ ] Run — all fail. Write `firestore.rules`. Run — all pass. Commit.

### Task 3: Functions — money, share codes, snapshot, pledge, totals

- [ ] Tests for `money.ts` (₹501 → 50100 paise; "1,10,000" → 11000000; rejects 0, negatives, > ₹5,00,000, more than 2 decimals).
- [ ] Tests for `shareCode.ts` (length 9, alphabet, collision retry with a stubbed store).
- [ ] Tests for `snapshot.ts`: given event + goals with `confirmedPaise`, output has `pctFunded` floored and capped at 100 and **no** names/amounts (assert by key whitelist).
- [ ] Tests for `pledge`: valid input writes `status: pending`; message HTML stripped and trimmed to 280; unknown or ended event → 404; 6th pledge in a minute from one IP for one code → 429; FCM send called once.
- [ ] Tests for `onContributionWrite`: pending→confirmed adds amount to the goal's `confirmedPaise` inside a transaction; confirmed→rejected subtracts; confirming twice changes nothing the second time; snapshot rebuilt after each.
- [ ] Implement until green. Deploy to the emulator only. Commit.

### Task 4: App — sign-in, event and goals, UPI setup

- [ ] Unit tests: `upi.dart` validates `name@bank` handles (lowercase, 3–50 chars, one `@`), builds the link per Global Constraints with `am` formatted `1100.00`; `money.dart` formats ₹1,10,000.
- [ ] Widget tests: event editor blocks save with 0 goals or > 6; target outside bounds shows an inline error; the Share button is disabled until "I sent ₹1 to myself and it arrived" is ticked after launching the self-test link.
- [ ] Implement screens (Google sign-in → event type/date/names → goals → UPI ID → self-test). Commit.

### Task 5: App — share link, WhatsApp text, QR card

- [ ] Test: share text contains the couple's names, the date and `https://lifafa.thevibecoder.co.in/<code>`; no amounts.
- [ ] Test: QR card renders the share URL (decode the generated image in the test).
- [ ] Implement share sheet + "Save QR card" (PNG, 1080×1350, couple names, date, QR). Commit.

### Task 6: Guest page — wishlist and give flow

- [ ] Playwright tests against a seeded emulator: page shows couple names, date and each goal's progress line with `%` only; no rupee totals unless `showTotals`; tapping ₹1,100 then "Pay with UPI" produces the exact `upi://` href; desktop viewport shows a QR with the same payload and a copy-VPA button; "I've paid" leads to `/thanks` and a `claimed` contribution exists; unknown code → friendly 404.
- [ ] Page weight budget: first load ≤ 100 KB JS (assert from the build manifest in CI).
- [ ] Implement with server components; the only client island is the give form. Commit.

### Task 7: App — register

- [ ] Tests: list groups pending / confirmed / cash; confirm moves a row and shows Undo for 5 s; Undo restores it and `confirmedPaise` is unchanged afterwards (emulator); search by guest name; cash entry works offline (Firestore offline mode in the test) and syncs on reconnect.
- [ ] Export: CSV and PDF generated on device with name, channel, amount, message, date; totals per channel.
- [ ] Implement. Commit.

### Task 8: Notifications and thank-yous

- [ ] Test: a pledge produces one FCM message to the owner and co-hosts with the guest name, not the amount.
- [ ] "Say thank you" opens WhatsApp with the couple's thank-you line (their own text from settings; no default copy invented).
- [ ] Implement. Commit.

### Task 9: Account deletion, privacy, release

- [ ] Test: `deleteAccount` removes events, goals, contributions, snapshots and the Auth user; snapshot URLs then 404.
- [ ] In-app "Delete account"; link documented on `https://www.thevibecoder.co.in/apps/lifafa/delete-account`.
- [ ] Update `apps-infra/apps/lifafa/app.json` (`status: development`, `repo`, `web.subdomain: true`, `web.url`), add icon, run `./tvc keys`, `./tvc check`; commit and push apps-infra.
- [ ] Attach `lifafa.thevibecoder.co.in` to the web project (`./tvc domains`), deploy, run the Playwright suite against production with a test event.
- [ ] `./tvc release lifafa --aab … --track internal`; install via internal sharing and walk the Review Focus list on a real phone with a real ₹1 UPI payment. Commit.
