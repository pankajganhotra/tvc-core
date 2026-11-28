# PlateWise — Product Design

Status: approved direction (owner said "go with your decisions", 28 Nov 2026) · Owner: TVC - TheVibeCoder · Date: 2026-11-28 · Name: PlateWise (working)

## 1. Intent

A calorie and diet tracker that understands Indian food. Snap a photo of the plate, get "2 roti, 1 bowl dal,
½ bowl sabzi, ~620 kcal" back in seconds, fix anything wrong with a tap, and see whether you are on course for
your goal weight and when you will reach it.

Why: the owner wants it for himself and sees a gap. Existing trackers (HealthifyMe, MyFitnessPal) either bury the
logging behind paywalls and coaching upsells or size portions in cups and ounces, not the bowls and rotis an Indian plate is made of. Success = the owner logs every
meal for 30 days without it feeling like a chore, and the projections match what the scale does.

## 2. Goals, non-goals, anti-goals

**Goals**
- Onboarding in under 2 minutes ends with BMI, a daily calorie target and a projected goal date.
- Logging a meal from a photo takes under 15 seconds including corrections.
- Daily view: calories and protein eaten vs target. Progress view: weight trend vs goal, projected date.
- Works on the free tiers only (Firebase Spark + Gemini free tier) for one to a few hundred users.

**Non-goals (Phase 1)**
- iOS, wearables/Google Fit sync, barcode scanning, micronutrients, recipes, coaching, social, paywall.
- Medical advice or condition-specific diets (diabetes, PCOS, pregnancy).

**Anti-goals (failure even if it works)**
- Pushing anyone below a safe intake or toward a too-fast loss to hit a date.
- Guilt mechanics: red shame screens, broken-streak nags.
- Selling or sharing food/body data; ads.

## 3. Constraints

- Same stack as Lifafa: Flutter (Dart 3), Riverpod, Firebase Auth (Google), Firestore with offline persistence,
  Firebase project `tvc-platewise` on **Spark**. No Cloud Functions, no Cloud Storage (both need Blaze).
- AI: **Firebase AI Logic** (`firebase_ai` package) → **Gemini Developer API, Flash model**, free tier. No own
  server and no API key in the app (AI Logic proxies; **App Check with Play Integrity** enforced so the quota can't
  be stolen). Model name is one constant in `lib/ai/model.dart`
  (shortcut: needs an app update when Google retires the model; move to Remote Config if that happens twice).
- Free-tier Gemini may use inputs to improve Google's models. Disclosed in onboarding and the privacy record;
  photos are resized to ≤1024 px and EXIF stripped before sending; never stored by us.
- Personal cap: 40 AI calls per user per day (counter in Firestore, checked client-side; it is a quota guard, not
  security). Over the cap → manual entry still works.
- applicationId `in.co.thevibecoder.platewise`; minSdk 26; Play internal testing first (`./tvc release platewise --track internal`).
- Energy in **kcal**, mass in **grams**, integers in storage (kcal int, grams int, body weight in grams int).

## 4. Approaches considered

| | Where photo AI runs | Verdict |
|---|---|---|
| **A (picked)** | Gemini Flash via Firebase AI Logic, free tier | No server, good on Indian dishes, structured JSON output. Cost: Google may train on free-tier inputs. |
| B | Ollama + Qwen2.5-VL on the owner's laptop | Private and free, but only works while the laptop is on and reachable, needs ~6 GB RAM, weaker dish recognition. |
| C | On-device model | Works offline, but too inaccurate on mixed Indian plates; nearly every entry needs manual fixing. |

## 5. How it works

### Onboarding (BMI → target)
Inputs: sex, birth year, height (cm or ft/in), current weight, goal weight, activity level (5 levels), optional
target date. Outputs shown on one screen:
- **BMI** = kg / m², with **Asian cut-offs** (WHO expert consultation 2004): <18.5 under, 18.5–22.9 normal,
  23–24.9 overweight, ≥25 obese. A goal weight below BMI 18.5 is refused with an explanation.
- **BMR** Mifflin-St Jeor; **TDEE** = BMR × activity factor (1.2 / 1.375 / 1.55 / 1.725 / 1.9).
- **Daily target** = TDEE − deficit (or + surplus for gain), 7700 kcal per kg. Rate presets 0.25 / 0.5 / 0.75 kg
  per week; hard limits: loss ≤ 1% body weight per week, intake never below **1200 kcal (female) / 1500 kcal
  (male)**. If a chosen target date needs more than that, show the earliest safe date instead.
- **Protein target** 1.2 g per kg of goal weight (shown, not enforced).
- Under 18 → no targets, just logging, with a note to talk to a doctor.

### Logging a meal
1. Camera or gallery → resize/strip → Gemini with a fixed prompt + **JSON schema** response:
   `{items:[{name, portion_text, grams, kcal, protein_g, carbs_g, fat_g, confidence}], meal_guess}`.
   The prompt asks for household units in English (piece, bowl, plate, glass, tbsp) and a separate "cooking oil/ghee"
   line when frying or tadka is visible.
2. Editable list: portion chips (½× / 1× / 1.5× / 2×) scale all macros; rename, delete, add item.
   Low-confidence items are highlighted.
3. Save → `entries` doc; meal (breakfast / lunch / snacks / dinner) defaults from time of day, changeable.

Also: **text log** ("2 aloo paratha with curd") through the same call without an image; **recents & favourites**
re-add with one tap, no AI call; **manual** item (name + kcal) when offline or over the cap.

### Progress & projections
- Weight log (any day; optional morning reminder). Trend = 7-day exponential moving average, so one salty dinner
  doesn't swing the chart.
- **Goal date from the scale**: linear fit of the trend over the last 21 days (needs ≥ 5 weigh-ins across ≥ 10 days,
  else "need more weigh-ins").
- **Goal date from the log**: average daily deficit (target-free TDEE − eaten) over 14 days ÷ 7700 kcal per kg.
- Show both; when they disagree by > 30%, say so plainly ("your log suggests faster than the scale; portions may be
  underestimated").
- Projected weight and BMI on the target date; calories vs target bars (14 days); 7-day protein average.
- Targets recompute when weight changes by ≥ 2 kg (TDEE drops as you lose).

## 6. Data model (Firestore, all under `users/{uid}`, owner-only rules)

- `users/{uid}`: profile (sex, birthYear, heightCm, activity, goalWeightG, ratePerWeekG, targetDate?), computed
  targets (kcal, proteinG), `aiDay` + `aiCount` (quota), `aiConsentAt`.
- `users/{uid}/entries/{id}`: date (yyyy-mm-dd, local), meal, createdAt, source (photo|text|recent|manual),
  items[] {name, portionText, grams, kcal, proteinG, carbsG, fatG, confidence?}, totals.
- `users/{uid}/weights/{yyyy-mm-dd}`: grams.
- `users/{uid}/favourites/{id}`: one item or a whole meal.
- Account deletion removes all of the above and the Auth user.

## 7. Risks

1. **AI calorie error** — oil/ghee is invisible in photos. Mitigation: editable list, oil line, scale-vs-log
   divergence warning.
2. **Quota theft / exhaustion** — App Check + per-user daily cap; manual path always works.
3. **Unsafe goals / disordered eating** — intake floors, max loss rate, BMI-18.5 goal floor, under-18 mode, no shame copy.
4. **Model retirement** — single constant; a smoke test fails loudly if the model 404s.

## 8. Success metrics
Owner logs ≥ 90% of days for 30 days; median photo-log time < 15 s; < 1 edit per item on average;
projected-vs-actual weight error at day 30 < 1 kg.

## 9. Left to the builder
- Chart library (fl_chart unless a TVC app already uses another).
- Exact prompt wording, kept in `lib/ai/prompt.dart`, checked against 10 photos of common plates.
- Play name check before release (fallbacks: Plate Check, MealWise).
