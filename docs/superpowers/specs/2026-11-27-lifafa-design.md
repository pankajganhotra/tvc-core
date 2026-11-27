# Shagun Lifafa — Product Design

Status: draft for review · Owner: TVC - TheVibeCoder · Date: 2026-11-27 · Name: Shagun Lifafa (working)

> **Decision, 27 Nov 2026 — no server.** No pledge recording and no Cloud Functions (Firebase Spark plan).
> Guests pay by UPI deep link, with their name in the payment note, and nothing is written online. The couple
> keeps the register by hand in the app (the payments show up in their own UPI app) and the app publishes
> `publicSnapshots/<code>` itself; Firestore rules let only the event owner write it, with whitelisted fields.
> Sections below that mention a `pledge` Function, "I've paid", rate limits or Function-maintained totals are
> superseded by this note.

## 1. Intent

A wedding gift wishlist for India where guests put their shagun toward something the couple is
actually saving for: "Honeymoon in Europe, ₹3,00,000", "First home down payment, ₹10,00,000".
Every guest sees each goal and how far it has got; the couple stops collecting a fourth mixer
grinder and a sixth dinner set.

Source: a reel by @uvichar_ (13 Nov 2026, 819K likes, 6.3K comments) that ends on "PLEASE,
someone build this in India!" and mocks up exactly this: a "dream wishlist" screen with goals and
a funding bar ("8% funded · goal ₹3,00,000"). Saved for TVC on 23 Nov 2026.

What the comments add:
- The custom already exists offline. In South Indian receptions guests hand over cash and write
  their name in a register; one comment puts it at "98% people do the same". The app digitises
  that register; it does not ask anyone to change behaviour.
- The objection is social, not technical: asking for money can read as begging ("abhi bheek
  maangna shuru kar de"), and some guests will not like funding someone else's dream. The product
  has to make the ask feel like a wishlist, keep amounts private, and keep the old "no gifts,
  please" option one tap away.

Why TVC: a consumer app with a real network effect (every wedding shows it to 200–500 guests),
a web surface that markets the app on every share, and no paid infrastructure beyond Firebase's
free tier at launch.

## 2. Goals, non-goals, anti-goals

**Goals**
- A couple can create a wishlist with goals and share it in under 3 minutes.
- A guest can contribute from the link in under 60 seconds, on any phone, without an app or account.
- Money goes straight from the guest's UPI app to the couple's UPI ID.
- The couple ends up with a complete shagun register (UPI and cash) they can export.

**Non-goals (for now)**
- Holding, pooling or paying out money; card or wallet payments; refunds.
- iOS app (guests on iPhone use the web page, which works there too), vendor marketplace,
  product registries with store links.
- Automatic payment verification (Phase 3).

**Anti-goals (failure even if it works)**
- TVC or the app ever touching the money, or charging guests a fee.
- Showing one guest what another gave, or a public leaderboard of amounts.
- Ads, or selling guest contact data.
- A guest flow that needs sign-up, OTP or an install.

## 3. Constraints

- **No custody.** Payments use UPI deep links (`upi://pay?pa=<couple VPA>&pn=<name>&am=<amount>&tn=<note>&cu=INR`)
  and a UPI QR for desktop. The app records a *pledge* and the guest's "I've paid"; nothing in
  TVC's systems moves money, so no payment-aggregator licence, KYC or GST on gift amounts.
- Contributions are **entered by the couple** in the register (UPI, cash, gifts), checked against their own UPI app;
  progress bars count what they have entered.
- Android first; Flutter stable, minSdk 26, targetSdk 35 (same toolchain as OpenPace / Settle Up).
- Backend: Firebase (Auth with Google sign-in, Firestore, Cloud Functions TS, FCM, Hosting off).
- Guest web page: Next.js on Vercel at `lifafa.thevibecoder.co.in/<code>` (apps-infra `web.subdomain`),
  reading public wishlist data through a Cloud Function; no guest login.
- Registered in apps-infra as slug `lifafa`, package `in.co.thevibecoder.lifafa`, policy pages at
  `https://www.thevibecoder.co.in/apps/lifafa/*`, support `support@thevibecoder.co.in`.
- Play: declare the app is **not** a payments app (it only launches the guest's own UPI app);
  re-check the Financial Features declaration before the first production release.
- Every release goes to Play Internal testing first (`./tvc release lifafa … --track internal`).

## 4. Feature set by phase

| Phase | Theme | Features |
|---|---|---|
| 1 | Wishlist & register (MVP) | Couple: Google sign-in; create event (wedding, reception, housewarming, baby shower, birthday); up to 6 goals (title, icon or photo, target ₹, optional note); couple's UPI ID with format check and a ₹1 self-test; share link, WhatsApp share text, QR card image for the invitation. Guest web: goals with % funded (no amounts by default), pick a goal, shagun-style amount chips (₹501, ₹1,100, ₹2,100, ₹5,100, custom), name, blessing message, "Pay with UPI", "I've paid". Couple app: incoming contributions (pending / confirmed), confirm in one tap, add cash and envelope gifts by hand, shagun register with search, CSV/PDF export, thank-you via WhatsApp. In-app account deletion. |
| 2 | Social polish | Hindi UI; invitation templates with the QR; "no gifts, just blessings" mode (messages only); co-hosts (both partners, a sibling); event-day mode for the gift table (fast cash entry); reminders to send thank-yous; goal-reached celebration card to share. |
| 3 | Verified payments | Optional payment-gateway path with automatic confirmation (Razorpay/Cashfree with direct settlement to the couple's account, the couple as merchant), only if Phase 1–2 data shows pending-but-unpaid pledges are a real problem. Needs legal review before any build. |
| 4 | Beyond weddings | Birthdays, farewells, group gifts for a colleague; reverse lookup: "what did I give at their wedding" from your own register. |

Each phase gets its own implementation plan; Phase 1's will be
`docs/superpowers/plans/2026-11-27-lifafa-phase1.md` (written 27 Nov 2026).

## 5. How it works (decided)

- **Couple app:** Flutter, Riverpod, Firestore offline persistence (the register must open at the
  venue with bad network), `share_plus`, `qr_flutter`, `url_launcher`, `pdf` for export.
- **Guest page:** server-rendered Next.js; the share code resolves to a public, cache-friendly
  snapshot (event title, goals, % funded, couple's display name and VPA). Pay buttons are plain
  `upi://` links (Android opens the UPI app chooser; iOS opens GPay/PhonePe/Paytm where installed);
  desktop shows the UPI QR with the amount filled in.
- **Contribution write path:** guest submits name, amount, goal, message → Cloud Function
  `pledge` validates, rate-limits per IP/code, stores `status: pending`, pushes an FCM
  notification to the couple. "I've paid" flips it to `claimed`. The couple confirms →
  `confirmed`; only confirmed amounts move the public bar.
- **Privacy defaults:** the public snapshot carries percentages only. Amount totals are visible
  to the couple; a per-event switch can show goal totals publicly, never per-guest amounts.
- **Account deletion:** in-app button → Function deletes events, contributions and the Auth user;
  documented on the TVC delete-account page.

## 6. Data model (Phase 1)

```
users/{uid}                     displayName, email, createdAt
events/{eventId}                ownerUid, coHostUids[], type, title, date, coupleNames,
                                vpa, payeeName, shareCode, showTotals (bool), status
events/{eventId}/goals/{goalId} title, icon | photoPath, targetPaise, order, confirmedPaise
events/{eventId}/contributions/{id}
                                goalId | null, guestName, guestPhone?, amountPaise, message,
                                channel (upi | cash | gift), status (pending | claimed |
                                confirmed | rejected), createdAt, confirmedAt
publicSnapshots/{shareCode}     eventTitle, coupleNames, date, vpa, payeeName,
                                goals[{id, title, icon, pctFunded}], updatedAt   (written by Function)
```

Amounts in paise (integers). `confirmedPaise` is maintained by a Function on contribution
writes, so clients never compute totals.

## 7. Risks

- **Unpaid "I've paid" claims.** Mitigated by couple confirmation; measured in Phase 1 to decide Phase 3.
- **Wrong UPI ID** sends guests' money to a stranger. Mitigated by the ₹1 self-test before sharing,
  and by showing the payee name the UPI app returns on the guest's confirmation screen.
- **Social awkwardness** of asking for money (the top objection in the comments). Mitigated by
  wishlist framing, private amounts, blessing-only mode in Phase 2, and copy reviewed by people
  who have recently married.
- **Fraud:** someone shares a fake wishlist with their own VPA. Shares come from the couple's own
  WhatsApp, so trust follows the sender; still add report-abuse on the guest page.
- **Play policy** on financial features: the app launches third-party UPI apps only; confirm the
  declaration wording before production.

## 8. Success metrics (first 3 months after production)

- 50 events created, 30 shared with at least 20 guest visits.
- Guest page → "Pay with UPI" tap rate ≥ 25%; claimed → confirmed rate ≥ 80%.
- At least 10% of guest visitors open the Play listing from the page footer ("Make your own wishlist").

## 9. Open questions

- Housewarming (gruh pravesh): included in Phase 1 (decided 27 Nov 2026, same flow).
- Pricing: free in Phase 1 (decided 27 Nov 2026); a paid invitation pack stays an open question for Phase 2. No ads either way.

## 10. Name

**Shagun Lifafa** (a lifafa is the envelope shagun is given in), slug `lifafa`. Chosen 27 Nov 2026 as the working name; check Play and trademark availability before the first public release.

## 11. Design brief (draft, impeccable "shape"; assumptions marked ⚑)

1. **Job and audience.** Two surfaces, two modes.
   - *Guest page* (Persuade, then Operate): a relative or friend taps a link in a WhatsApp group or scans the QR on a printed card, often at the venue, on a mid-range Android phone with patchy data. They want to give shagun quickly, without it feeling like a payment form.
   - *Couple app* (Operate): the couple, often a sibling or parent helping, sets goals before the wedding and reconciles the register after it, sometimes over hundreds of entries.
2. **Outcome and proof.** Guest: pick a goal → amount → pay in their UPI app → "I've paid" in under 60 seconds. Couple: every rupee in the register, matched or flagged. What only this product can claim: the gift goes to something the couple chose, and nobody sees what anyone else gave.
3. **Direction.** The guest page reads like a wedding card, not a fintech app: the couple's names and date set large, warm paper tones, one restrained festive accent, goals as cards with a progress line, the pay step one thumb-reach away. ⚑ Typeface pairing and palette to be chosen in new-work with the user; no gold-foil clichés, no stock "Indian wedding" clip art.
4. **Scope and boundaries.** Phase 1: guest page (view, contribute, thank-you state) and couple app (create event, goals, UPI test, share, register, confirm, export). Anti-goals: amounts on public view, leaderboards, a sign-up wall for guests, anything that looks like a payment app or a loan.
5. **States and ranges.** Goals 1–6; title up to 40 characters; targets ₹5,000–₹50,00,000; guests 20–1,500 per event; register up to ~800 rows. States: no goals yet, goal fully funded (still accepts blessings), event over, UPI app not installed (desktop or iPhone without GPay → QR + VPA copy), payment cancelled in the UPI app, slow network (page must work under 100 KB of JS on 3G).
6. **Interaction and layout.** Guest page: single column, couple header → goals → sticky "Give shagun" bar; amount chips first, custom amount second; message optional. After paying: a full-screen thank-you with the couple's own line. Couple app: register as a dense list with search and filters (pending / confirmed / cash), one-tap confirm with undo.
7. **Constraints and open decisions.** Hindi and English from Phase 2 (copy written so Hindi fits: no idioms that do not translate). WCAG AA contrast on the paper palette. housewarming in Phase 1 and free pricing (decided 27 Nov 2026). The builder must not invent: the couple's thank-you copy, any claim about safety or verification of payments.

## 12. Security notes (security-guidance lens)

- **Public surface is read-mostly.** `publicSnapshots` is the only world-readable data; it never holds per-guest names or amounts. Firestore rules deny direct client reads of `contributions` to anyone but the owner and co-hosts.
- **Pledge endpoint abuse.** `pledge` Function: per-IP and per-shareCode rate limits, amount bounds (₹1–₹5,00,000), message length ≤ 280, strip HTML, App Check on the couple app, reCAPTCHA Enterprise score on the guest page only if abuse appears (not by default, to keep guests friction-free).
- **Share codes** are random 8–10 character base32 (not sequential, not derived from names) so wishlists cannot be enumerated.
- **VPA handling.** Validate format server-side; show the payee name returned by the UPI app on the guest's screen; never let a co-host change the VPA without the owner's re-confirmation (prevents a hijacked co-host account redirecting money).
- **PII.** Guest phone is optional and visible only to the couple; register exports are generated on device, not stored in the cloud.
- **Deletion.** Account deletion removes events, contributions and snapshots; documented on the TVC delete-account page.
