# PlateWise Phase 1 (Photo Log, Targets, Projections) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An Android app where the owner sets a weight goal from BMI-based onboarding, logs meals by photo or text through Gemini, logs weight, and sees calories vs target and two projected goal dates — live on Play internal testing.

**Architecture:** One Flutter app, no server. Pure Dart `domain/` (body math, projections, portion scaling) holds every number and is fully unit-tested; `ai/` wraps Firebase AI Logic behind one interface so tests use a fake; `data/` is a Firestore repo under `users/{uid}` with offline persistence; `ui/` is four tabs (Today, Log, Progress, Settings) plus onboarding.

**Tech Stack:** Flutter stable / Dart 3.14, flutter_riverpod 3, firebase_core, firebase_auth (Google via `signInWithProvider`), cloud_firestore, firebase_ai, firebase_app_check, image_picker, image (resize + EXIF strip), fl_chart, intl; flutter_test, fake_cloud_firestore.

**Spec:** `docs/superpowers/specs/2026-11-28-platewise-design.md`

## Global Constraints

- Repo `~/Projects/platewise`, GitHub `pankajganhotra/platewise` (private); Flutter app in `app/`.
- applicationId `in.co.thevibecoder.platewise`; display name `PlateWise`; minSdk 26.
- Firebase project `tvc-platewise`, **Spark** plan: no Cloud Functions, no Cloud Storage.
- Storage units: kcal `int`, grams `int`, body weight in grams `int`; dates as local `yyyy-mm-dd` strings.
- BMI bands (Asian): `<18.5` under, `18.5–22.9` normal, `23–24.9` overweight, `≥25` obese.
- BMR Mifflin-St Jeor: `10·kg + 6.25·cm − 5·age + 5` (male) / `− 161` (female). Activity factors 1.2 / 1.375 / 1.55 / 1.725 / 1.9.
- 7700 kcal per kg. Rate presets 250 / 500 / 750 g per week. Max loss 1% body weight per week. Intake floor 1200 kcal (female) / 1500 kcal (male). Goal BMI floor 18.5. Protein target 1.2 g per kg goal weight. Under 18 → no targets.
- AI: Gemini Flash via Firebase AI Logic (Gemini Developer API); model name only in `lib/ai/model.dart`; App Check (Play Integrity; debug provider in debug builds) enforced. Images ≤ 1024 px long edge, JPEG q80, EXIF stripped. Cap 40 AI calls per user per local day.
- App name, UI copy and portion units in English only (no Hindi names or words such as katori; dish names like roti or dal are fine).
- No ads, analytics or crash SDK. No guilt copy (no "you failed"; over target is shown in neutral ink, not red).
- Commits as `Pankaj Ganhotra <pankajganhotra021@gmail.com>`. Release via `./tvc release platewise --track internal`.

## Review Focus

1. **Model returns junk** (non-JSON, negative grams, 40 000 kcal for one roti, empty list) — parse rejects, UI says "Couldn't read that plate, add it by hand", nothing saved. Tested in Task 3.
2. **Unit mix-ups** — ft/in height and lb weight must store cm/grams exactly; 5'9" → 175 cm. Tested in Task 1.
3. **Day boundary** — a meal at 23:50 belongs to that day, one at 00:10 to the next, in local time, including the AI-quota day. Tested in Tasks 3 and 4.
4. **Sparse or flat weigh-ins** — 4 weigh-ins, all on one day, a flat or wrong-direction trend → "need more weigh-ins" / "not on course at this pace", never a date in 2400 or a crash. Tested in Task 2.
5. **Offline at a restaurant** — photo log says it needs a connection; text/recent/manual still save and sync later. Tested in Task 4.

---

## File Structure

```
platewise/app/
  lib/main.dart                    Firebase + App Check init, Firestore persistence, ProviderScope
  lib/providers.dart               repo, uid, profile, day entries, weights
  lib/domain/body.dart             Profile, bmi, bmiBand, bmr, tdee, planTargets, earliestSafeDate
  lib/domain/units.dart            ft/in ↔ cm, lb ↔ g, formatting
  lib/domain/food.dart             FoodItem, MealEntry, scaleItem, mealForTime
  lib/domain/projection.dart       emaTrend, scaleGoalDate, logGoalDate, diverges
  lib/ai/model.dart                const kGeminiModel
  lib/ai/prompt.dart               system prompt + response schema
  lib/ai/meal_reader.dart          MealReader, GeminiMealReader, parseMealJson
  lib/ai/image_prep.dart           prepareImage → resized, EXIF-free JPEG
  lib/data/repo.dart               PlateWiseRepo
  lib/ui/{onboarding,today,log,progress,settings}/
  test/                            unit + widget tests, test/fixtures/*.json model replies
platewise/firestore.rules, firebase.json, .github/workflows/app.yml
```

---

### Task 1: Repo, Firebase, body math and onboarding

**Files:** `lib/domain/body.dart`, `lib/domain/units.dart`, `lib/ui/onboarding/*`, `test/body_test.dart`, `test/units_test.dart`, `test/onboarding_test.dart`; apps-infra `apps/platewise/app.json`.

**Interfaces — Produces:**
- `enum Sex { male, female }`; `enum Activity { sedentary, light, moderate, active, veryActive }` (factors per Global Constraints)
- `class Profile { Sex sex; int birthYear; int heightCm; int weightG; int goalWeightG; Activity activity; int ratePerWeekG; String? targetDate; }` + `toMap/fromMap`
- `double bmi(int weightG, int heightCm)`; `String bmiBand(double bmi)` → `under|normal|overweight|obese`
- `int bmr(Profile p, int year)`; `int tdee(Profile p, int year)`
- `class Targets { int kcal; int proteinG; int ratePerWeekG; bool limited; }` (`limited` = floor or max rate applied)
- `Targets? planTargets(Profile p, int year)` → null when age < 18
- `String earliestSafeDate(Profile p, String today)`; `String? validateGoal(Profile p)` → error text or null
- `int cmFromFtIn(int ft, int inch)`; `int gramsFromLb(double lb)`; `String fmtKg(int g)`

- [ ] Create repo; `flutter create --org in.co.thevibecoder --project-name platewise app`; Firebase `tvc-platewise` (Auth Google, Firestore asia-south1, AI Logic with Gemini Developer API, App Check Play Integrity); `google-services.json`; debug SHA-1 registered. `./tvc new platewise --name PlateWise --tagline "Snap your plate, know your calories"`. Commit + push apps-infra.
- [ ] Write tests:
  - `bmi(70000,175)` ≈ 22.86 → `normal`; `bmi(72000,175)` ≈ 23.5 → `overweight`; 25.0 → `obese`; 18.4 → `under`.
  - male, 30 y, 175 cm, 80 kg: `bmr` = 1749; `tdee` (moderate) = 2711.
  - 500 g/week → kcal = tdee − 550. Female whose plan would dip below 1200 → 1200, `limited`. 60 kg asking 750 g/week → `ratePerWeekG` 600, `limited`.
  - `validateGoal` with goal BMI 17.9 → non-null; age 16 → `planTargets` null.
  - `earliestSafeDate` 80 → 72 kg male (1% = 800 g/week) from `2026-12-01` → `2027-02-09`.
  - `cmFromFtIn(5,9)` = 175; `gramsFromLb(154.3)` within 69 980–70 000.
  - Widget: can't continue with height 0 or goal BMI < 18.5; result screen shows BMI, band, kcal target, date.
- [ ] Run `flutter test` — FAIL. Implement. Run — PASS; `flutter analyze` — "No issues found". Commit.

### Task 2: Projections

**Files:** `lib/domain/projection.dart`, `test/projection_test.dart`.

**Interfaces — Consumes:** `Profile`, `tdee`. **Produces:**
- `List<(String, double)> emaTrend(Map<String,int> weightsG, {int days = 7})` — α = 2/(days+1), one point per day, gaps carry the last value.
- `sealed class Projection` = `OnCourse(String date)` | `NeedMoreData()` | `NotOnCourse()`
- `Projection scaleGoalDate(Map<String,int> weightsG, int goalWeightG, String today)` — least squares on the last 21 days of trend; needs ≥ 5 weigh-ins spanning ≥ 10 days; slope 0, wrong sign, or > 3 years out → `NotOnCourse`.
- `Projection logGoalDate({required int tdee, required Map<String,int> kcalByDay, required int weightG, required int goalWeightG, required String today})` — last 14 days that have entries; needs ≥ 7 such days.
- `bool diverges(Projection a, Projection b)` — both `OnCourse` and days-to-goal differ > 30%.
- `int projectedWeightG(Map<String,int> weightsG, String date)`.

- [ ] Tests: steady −0.5 kg/week from 80 kg, goal 75 → 10 weeks out (±3 days); 4 weigh-ins → `NeedMoreData`; 6 weigh-ins on one day → `NeedMoreData`; flat → `NotOnCourse`; rising with a loss goal → `NotOnCourse`; 550 kcal/day deficit for 14 days with 5 kg to go → 70 days; `diverges` true at 50 vs 80 days, false at 70 vs 80.
- [ ] FAIL → implement → PASS. Commit.

### Task 3: Meal reader (Gemini) and food math

**Files:** `lib/domain/food.dart`, `lib/ai/{model,prompt,meal_reader,image_prep}.dart`, `test/food_test.dart`, `test/meal_reader_test.dart`, `test/fixtures/{plate_ok,not_json,absurd,empty}.json`.

**Interfaces — Produces:**
- `class FoodItem { String name; String portionText; int grams; int kcal; int proteinG; int carbsG; int fatG; double? confidence; }`
- `class MealEntry { String id; String date; String meal; String source; List<FoodItem> items; int createdAtMs; }` + `totals`
- `FoodItem scaleItem(FoodItem i, double factor)` (rounds each field)
- `String mealForTime(DateTime local)` — breakfast < 11:00 ≤ lunch < 16:00 ≤ snacks < 19:00 ≤ dinner
- `abstract class MealReader { Future<List<FoodItem>> fromImage(Uint8List jpeg); Future<List<FoodItem>> fromText(String text); }`
- `List<FoodItem> parseMealJson(String raw)` — throws `MealReadError`
- `Future<Uint8List> prepareImage(Uint8List raw)`

- [ ] Tests: `scaleItem` ½× of a 240 kcal item → 120, macros halved; `mealForTime` 10:59 → breakfast, 23:50 → dinner; `parseMealJson(plate_ok)` → 4 items, first `roti`; `not_json` and `empty` → `MealReadError`; `absurd` → `MealReadError` (bounds 0 < kcal ≤ 3000, 0 < grams ≤ 2000 per item); `prepareImage` on a 4000×3000 JPEG with GPS EXIF → long edge 1024, no EXIF.
- [ ] `GeminiMealReader`: `FirebaseAI.googleAI().generativeModel(model: kGeminiModel, generationConfig: json mime + schema from prompt.dart)`. Prompt asks for household units in English (piece, bowl, plate, glass, tbsp) and a separate "Cooking oil/ghee" item when frying or tadka is visible. Network path is checked in Task 6, not unit-tested.
- [ ] FAIL → implement → PASS. Commit.

### Task 4: Repo, rules, quota, offline

**Files:** `lib/data/repo.dart`, `lib/providers.dart`, `lib/main.dart`, `firestore.rules`, `test/repo_test.dart`, `test/offline_test.dart`.

**Interfaces — Consumes:** `Profile`, `planTargets`, `MealEntry`. **Produces:** `PlateWiseRepo(FirebaseFirestore db)`:
`Stream<Profile?> profile(String uid)`; `Future<void> saveProfile(String uid, Profile p)` (writes `targets` too);
`Stream<List<MealEntry>> day(String uid, String date)`; `addEntry`, `updateEntry`, `deleteEntry`;
`Stream<Map<String,int>> kcalByDay(String uid, String from, String to)`; `Stream<Map<String,int>> weights(String uid)`; `setWeight(uid, date, grams)`;
`Stream<List<MealEntry>> recents(String uid, {int limit = 15})`; `favourites`, `toggleFavourite`;
`Future<bool> takeAiCall(String uid, String today)` (transaction; resets on a new `aiDay`; false after 40);
`Future<void> deleteAccount(String uid)`.

- [ ] Tests (fake_cloud_firestore): entry lands at `users/{uid}/entries` with its date; `takeAiCall` true ×40 then false, true again with tomorrow's date; `deleteAccount` leaves nothing under `users/{uid}`; `saveProfile` writes targets equal to `planTargets`; `setWeight` 2 kg below the profile weight updates `weightG` and lowers `targets.kcal`, 1.9 kg below changes neither.
- [ ] `firestore.rules`: owner-only read/write on `users/{uid}` and subcollections; everything else denied. Verify with the emulator (`firebase emulators:exec`), owner allowed / stranger denied.
- [ ] Offline widget test: reader throwing `SocketException` → "Photo logging needs a connection"; manual add still saves.
- [ ] FAIL → implement → PASS. `firebase deploy --only firestore:rules --project tvc-platewise`. Commit.

### Task 5: UI — Today, Log, Progress, Settings

**Files:** `lib/ui/**`, `test/ui_test.dart`.

- [ ] Widget tests (fake repo + fake `MealReader`): photo flow lists parsed items; ½× chip halves the total; deleting an item updates the total; Save adds one entry; confidence < 0.5 is highlighted; over-target day shows "120 kcal over" in neutral ink; recents re-add makes no reader call; quota used up → camera disabled with "40 photo logs used today, add by hand"; first photo log shows the AI consent sheet once and stores `aiConsentAt`; `NeedMoreData` shows the "need more weigh-ins" copy; diverging projections show the portions note; Settings profile edit recomputes targets; Delete account needs the word DELETE typed, then calls `deleteAccount` and signs out.
- [ ] FAIL → implement → PASS. Commit.

### Task 6: Release

- [ ] Real phone, debug build with App Check debug token: a real photo of a home-cooked plate returns items in < 10 s; text "2 aloo paratha with curd" returns 2–3 items.
- [ ] `apps/platewise/app.json`: privacy (accounts; body measurements, food log; meal photos processed by Google Gemini, not stored, disclosed in `extra`); `thirdParties` [firebase-auth, firebase-firestore, firebase-ai-logic, firebase-app-check, google-sign-in]; listing texts; icon. `./tvc keys`, `./tvc check`; commit + push apps-infra.
- [ ] Release keystore; its SHA-1 in Firebase; `./tvc release platewise --aab … --track internal`; install; log every meal for 3 days; file bugs. Commit.
