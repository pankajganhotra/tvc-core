# OpenPace — Product Design

Status: draft for review · Owner: TVC - TheVibeCoder · Date: 2026-10-20

## 1. Intent

A Strava-class activity tracker for runners, riders, walkers and hikers where **every feature
is free**. Strava keeps its most useful tools behind a subscription (route building, segment
leaderboards, live segments, safety beacon, training load and fitness trends, heatmaps,
detailed analysis). OpenPace ships all of them unlocked, so the pitch is simple: *everything
Strava charges for, free*.

Why TVC: it shows the studio can ship a serious, sensor-heavy, offline-first app with a real
backend, and it reuses the TVC pipeline (registry, signing keys, policy pages, Play releases).

## 2. Goals, non-goals, anti-goals

**Goals**
- Record runs, rides, walks and hikes reliably for hours with the screen off, offline.
- Match Strava's paid feature set over the phases in §4, with no paywall at any point.
- Feel fast: activity saved and analysed on-device the moment you stop.
- Respect location privacy by default (privacy zones, followers-only sharing).

**Non-goals (for now)**
- iOS (Phase 7; Flutter keeps the door open), web dashboard, Wear OS app before Phase 6.
- Turn-by-turn voice navigation; we show the route line and a cue sheet.
- Coaching plans written by humans.

**Anti-goals (failure even if it works)**
- Any paywall, "Pro" badge, trial, or feature limit.
- Ads anywhere, or selling/sharing location data.
- Losing a recorded activity (crash, kill, reboot, no network).
- Draining more than ~8%/hour battery while recording on a mid-range phone.

## 3. Constraints

- Android first; minSdk 26, targetSdk 35. Flutter stable 3.35, Dart 3.9.
- Recording runs in a **foreground service** started from the UI with
  `foregroundServiceType="location"`; no `ACCESS_BACKGROUND_LOCATION` (avoids Play's background
  location review).
- Maps from OpenStreetMap: MapLibre GL with OpenFreeMap tiles (no API key, no per-view cost).
- Backend: Firebase (Auth, Firestore, Cloud Storage, Cloud Functions TS, FCM). Firestore holds
  summaries only; full GPS tracks live in Cloud Storage as gzipped encoded polylines, to control cost.
- Registered in apps-infra: slug `openpace`, name `OpenPace`, package `in.co.thevibecoder.openpace`,
  policy pages at `https://www.thevibecoder.co.in/apps/openpace/*`, support `support@thevibecoder.co.in`.
- Every release goes to Play **Internal testing** first (`./tvc release openpace … --track internal`).

## 4. Feature set by phase

| Phase | Theme | Features (all free) |
|---|---|---|
| 1 | Record & history (MVP) | Run/ride/walk/hike recording; live time, distance, pace/speed, elevation; auto-pause; per-km splits; lock-screen notification; crash-safe local storage; activity detail with map, splits, pace and elevation charts; history and weekly totals; GPX export/import; privacy zones; Google sign-in; cloud backup and sync; in-app account deletion |
| 2 | Training analytics | BLE heart-rate straps; Health Connect import; HR zones; relative effort (TRIMP); fitness/fatigue/form (CTL/ATL/TSB); best efforts and PRs (400 m to marathon, ride power curve); goals; training calendar; matched-route comparison; race-time prediction |
| 3 | Routes & segments | Route builder (snap-to-roads via openrouteservice through a caching Function); offline map regions; personal heatmap; create segments from activities; server-side segment matching; leaderboards (all-time, year, friends, age/gender); live segments with on-device start/finish alerts |
| 4 | Social | Follow, feed, kudos, comments, photos, clubs, user-created challenges, group-activity matching, per-activity visibility |
| 5 | Safety | Live location share link (Beacon equivalent) viewable on the web; scheduled check-in; SOS share |
| 6 | Integrations | Wear OS companion; FIT/TCX import (Garmin, Coros); Strava archive import; Health Connect write-back |
| 7 | iOS | iOS build, HealthKit, App Store release |

Each phase gets its own implementation plan; Phase 1's is
`docs/superpowers/plans/2026-10-20-openpace-phase1.md`.

## 5. How it works (decided)

- **App:** Flutter, Riverpod for state, Drift (SQLite) for local storage, `geolocator` position
  stream with Android foreground-notification config, `maplibre_gl`, `fl_chart`,
  `flutter_blue_plus` (Phase 2), `health` (Phase 2).
- **Offline first:** every point is written to SQLite as it arrives; the cloud is a backup and
  sharing layer, never required to record or view.
- **Domain logic in pure Dart** (distance, smoothing, splits, auto-pause, stats) so it is unit
  tested without devices.
- **Track storage:** points → Google encoded polyline (5-digit precision) plus parallel arrays for
  time, elevation and HR → gzip → `gs://<bucket>/tracks/{uid}/{activityId}.json.gz`.
  Firestore `users/{uid}/activities/{activityId}` holds the summary.
- **Privacy zones:** stored per user; points within the zone radius are removed from anything
  shared, exported or uploaded for others to see. The owner's private copy keeps the full track.
- **Account deletion:** in-app button → Cloud Function deletes Firestore docs, Storage tracks and
  the Auth user; URL documented on the TVC delete-account page.

## 6. Data model (Phase 1)

- `Activity { id (uuid v4), sport (run|ride|walk|hike), startedAt (UTC), endedAt, movingSeconds,
  elapsedSeconds, distanceMeters, elevationGainMeters, avgSpeedMps, maxSpeedMps, title, notes,
  syncState (local|uploading|synced|failed) }`
- `TrackPoint { activityId, seq, time (UTC ms), lat, lng, altitude?, accuracy, speed? }`
- `PrivacyZone { id, lat, lng, radiusMeters (200|400|800|1600) }`

## 7. Privacy, policy and Play

- TVC registry privacy flags: accounts ✓, analytics ✗, crash reporting ✓ (Crashlytics), ads ✗,
  purchases ✗. Data collected: precise location (activities), name/email (account), fitness data
  (Phase 2: heart rate). Third parties: `google-play-services`, `firebase-auth`,
  `firebase-firestore`, `firebase-storage`, `firebase-crashlytics`, plus a new catalog entry for
  OpenStreetMap/OpenFreeMap tiles.
- Play Data safety: precise location (collected, optional upload, encrypted in transit,
  deletable), personal info (email, name), app activity. No data sold or shared for ads.
- Foreground service permission declaration: "location — user-started workout recording".

## 8. Success

- Phase 1 on internal testing within two weeks of starting.
- Zero lost activities across 50 test recordings, including OS-kill and reboot tests.
- GPS distance within 2% of a measured 5 km course.

## 9. Left to the builder

Visual design within Material 3 (TVC accent `#2C5BF6`), exact chart styling, empty-state copy,
and folder layout inside the structure given in the Phase 1 plan.
