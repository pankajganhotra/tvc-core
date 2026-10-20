# OpenPace Phase 1 (Record & History) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ship an Android app that records runs/rides/walks/hikes reliably offline, shows history and analysis, backs up to the cloud, and is live on Play internal testing.

**Architecture:** Flutter app with pure-Dart domain logic (`lib/domain`), Drift SQLite as the source of truth (`lib/data`), a recorder state machine fed by an injectable `LocationSource` (`lib/recording`), Riverpod-wired UI (`lib/ui`), and Firebase sync as a background layer (`lib/sync`). Tracks are written point-by-point so nothing is lost if the process dies.

**Tech Stack:** Flutter 3.35 / Dart 3.9, flutter_riverpod 2, drift 2 + sqlite3_flutter_libs, geolocator 13, permission_handler 11, maplibre_gl 0.22, fl_chart 0.69, gpx 2, uuid 4, firebase_core/auth/firestore/storage/crashlytics, google_sign_in 6, Cloud Functions (TypeScript, Node 22).

**Spec:** `docs/superpowers/specs/2026-10-20-openpace-design.md`

## Global Constraints

- App code lives in the apps-infra monorepo at `projects/openpace/` (all app paths below are relative to it; run flutter commands from there). Commit to the current apps-infra branch.
- applicationId `in.co.thevibecoder.openpace`; display name `OpenPace`; minSdk 26; targetSdk 35.
- Recording = foreground service type `location`; never request `ACCESS_BACKGROUND_LOCATION`.
- Map style URL: `https://tiles.openfreemap.org/styles/liberty`.
- All times stored UTC epoch ms; display in device local time.
- Units: metric by default (km, min/km); ride shows km/h instead of pace.
- No paywall, ads or feature flags that lock features — ever.
- Commits as `Pankaj Ganhotra <pankajganhotra021@gmail.com>`.

## Review Focus

1. **Process killed mid-recording** (OS, swipe-away, reboot): on next launch the unfinished activity is offered for resume or save with every point already written — test in Task 5.
2. **GPS gap** (tunnel, >30 s without fixes): no straight-line distance spike or speed spike across the gap; moving time excludes the gap — test in Task 2.
3. **Permission revoked or location turned off while recording**: recorder pauses with a visible reason instead of crashing or silently recording nothing — test in Task 5.
4. **Very long activity** (8 h, ~30k points): detail screen opens in under 1 s because charts use downsampled points — test in Task 8.
5. **Offline at save, online later**: activity shows "Waiting to sync" and uploads exactly once when connectivity returns, even after app restart — test in Task 11.

---

## File Structure

```
openpace/
  lib/
    main.dart                         app entry, ProviderScope, Firebase init
    domain/geo.dart                   haversine, bearing helpers
    domain/track_point.dart           TrackPoint value type
    domain/track_filter.dart          GPS noise filter
    domain/track_stats.dart           TrackStats + computeStats()
    domain/splits.dart                Split + computeSplits()
    domain/autopause.dart             AutoPauseDetector
    domain/privacy_zone.dart          PrivacyZone + applyPrivacyZones()
    domain/format.dart                pace/distance/duration formatting
    data/db.dart                      Drift database (Activities, TrackPoints, PrivacyZones)
    data/activity_repository.dart     ActivityRepository
    recording/location_source.dart    LocationSource interface + GeolocatorLocationSource
    recording/recorder.dart           Recorder state machine
    recording/permissions.dart        LocationPermissionGate
    io/gpx.dart                       exportGpx / importGpx
    sync/track_codec.dart             encode/decode gz polyline payload
    sync/sync_service.dart            SyncService (queue + upload)
    ui/record_screen.dart             live recording
    ui/activity_screen.dart           detail: map, splits, charts
    ui/history_screen.dart            list + weekly totals
    ui/settings_screen.dart           privacy zones, account, delete account
  functions/src/index.ts              deleteAccount callable
  test/...                            mirrors lib/
```

---

### Task 1: Project, signing and TVC registration

**Files:**
- Create: `projects/openpace` via `flutter create --org in.co.thevibecoder --project-name openpace --platforms android projects/openpace`
- Modify: `android/app/build.gradle.kts` (applicationId, minSdk 26, key.properties signing from `templates/android/signing.gradle.kts` in apps-infra), `android/app/src/main/AndroidManifest.xml` (`android:label="OpenPace"`)
- Create: `.github/workflows/openpace-release.yml` (apps-infra repo root) calling `./.github/workflows/android-release.yml` with `package-name: in.co.thevibecoder.openpace`, `working-directory: projects/openpace`, trigger on tags `openpace-v*` and manual dispatch
- Create (apps-infra): `apps/openpace/app.json` via `./tvc new openpace --name "OpenPace" --tagline "Every Strava feature, free"`
- Test: `test/smoke_test.dart`

**Interfaces:**
- Produces: buildable app shell `OpenPaceApp` widget in `lib/main.dart`.

- [ ] **Step 1:** Create the project and set applicationId/minSdk/label as above.
- [ ] **Step 2:** Write `test/smoke_test.dart`: pump `OpenPaceApp`, expect `find.text('OpenPace')` in the app bar.
- [ ] **Step 3:** Run `flutter test test/smoke_test.dart` — expect PASS.
- [ ] **Step 4:** In apps-infra run `./tvc new openpace --name "OpenPace" --tagline "Every Strava feature, free"`, `./tvc keys gen openpace`, `./tvc keys props openpace projects/openpace/android`; set privacy flags per spec §7; `./tvc check` passes.
- [ ] **Step 5:** `flutter build appbundle --release`; `keytool -printcert -jarfile build/app/outputs/bundle/release/app-release.aab` SHA-256 equals `apps/openpace/app.json` `signing.uploadKeySha256`.
- [ ] **Step 6:** Commit `feat(openpace): scaffold app and register in TVC`.

### Task 2: Geo math, GPS filter and stats

**Files:**
- Create: `lib/domain/geo.dart`, `lib/domain/track_point.dart`, `lib/domain/track_filter.dart`, `lib/domain/track_stats.dart`
- Test: `test/domain/geo_test.dart`, `test/domain/track_filter_test.dart`, `test/domain/track_stats_test.dart`

**Interfaces:**
- Produces:
  - `double haversineMeters(double lat1, double lng1, double lat2, double lng2)` (Earth radius 6371008.8 m)
  - `class TrackPoint { final int timeMs; final double lat, lng; final double? altitude; final double accuracy; final double? speed; }` (const ctor, `==`)
  - `List<TrackPoint> filterTrack(List<TrackPoint> raw, Sport sport)` — drops points with `accuracy > 25`, points implying speed above `maxSpeedMps[sport]` (run 12, walk 4, hike 4, ride 30), and moves under 2 m from the last kept point
  - `enum Sport { run, ride, walk, hike }`
  - `class TrackStats { distanceMeters, movingSeconds, elapsedSeconds, elevationGainMeters, avgSpeedMps, maxSpeedMps }`
  - `TrackStats computeStats(List<TrackPoint> pts, {int gapSeconds = 30})` — segments separated by a time gap > `gapSeconds` add no distance or moving time across the gap; elevation gain uses a 5-point moving average then counts climbs only after a 3 m hysteresis

- [ ] **Step 1: Write failing tests**
  - `haversineMeters(0,0,0,1)` ≈ 111195.08 (±0.5)
  - filter drops a point with accuracy 40; drops a 200 m jump within 1 s for `Sport.run`; keeps a 5 m move
  - stats: 11 points 100 m apart, 30 s apart → distance 1000 ±1, moving 300 s
  - gap: points at t=0, 10 s, then t=400 s 2 km away → distance excludes the 2 km jump, moving time 10 s (Review Focus 2)
  - elevation: altitudes [100,101,100,101,…] noise → gain 0; steady climb 100→130 → gain 30 ±1
- [ ] **Step 2:** Run `flutter test test/domain` — expect FAIL (undefined symbols).
- [ ] **Step 3:** Implement the signatures above.
- [ ] **Step 4:** Run `flutter test test/domain` — expect PASS.
- [ ] **Step 5:** Commit `feat(domain): geo math, GPS filter, stats`.

### Task 3: Splits, auto-pause and formatting

**Files:**
- Create: `lib/domain/splits.dart`, `lib/domain/autopause.dart`, `lib/domain/format.dart`
- Test: `test/domain/splits_test.dart`, `test/domain/autopause_test.dart`, `test/domain/format_test.dart`

**Interfaces:**
- Consumes: `TrackPoint`, `Sport`, `haversineMeters` (Task 2)
- Produces:
  - `class Split { final int index; final double meters; final int seconds; final double elevationDelta; }`
  - `List<Split> computeSplits(List<TrackPoint> pts, {double splitMeters = 1000})` — last partial split included with its real meters
  - `class AutoPauseDetector { AutoPauseDetector(Sport sport); bool update(TrackPoint p); bool get paused; }` — pauses after 10 s below `pauseSpeed` (run/walk/hike 0.5 m/s, ride 1.5 m/s), resumes on first point above `2 × pauseSpeed`
  - `String formatPace(double mps)` → `"5:30 /km"`; `formatSpeed(double mps)` → `"24.3 km/h"`; `formatDistance(double m)` → `"5.02 km"` (≥1 km) or `"850 m"`; `formatDuration(int s)` → `"1:02:03"` / `"12:05"`; pace for speed < 0.3 m/s → `"–:–– /km"`

- [ ] **Step 1: Write failing tests:** 2.5 km straight track at constant speed → 3 splits with meters [1000, 1000, 500]; autopause: 12 s of 0.2 m/s for run → `paused == true`, then 1.2 m/s → `false`; `formatPace(1000/330)` == `"5:30 /km"`; `formatDuration(3723)` == `"1:02:03"`.
- [ ] **Step 2:** Run `flutter test test/domain` — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test test/domain` — PASS.
- [ ] **Step 5:** Commit `feat(domain): splits, auto-pause, formatting`.

### Task 4: Local database and repository

**Files:**
- Create: `lib/data/db.dart`, `lib/data/activity_repository.dart`
- Test: `test/data/activity_repository_test.dart` (in-memory `NativeDatabase.memory()`)

**Interfaces:**
- Consumes: `TrackPoint`, `Sport`, `TrackStats`, `computeStats`, `filterTrack`
- Produces (`ActivityRepository`):
  - `Future<String> start(Sport sport, DateTime startedAt)` → new activity id (uuid v4), `syncState = local`, `endedAt = null`
  - `Future<void> appendPoint(String id, TrackPoint p)` — single insert, `seq` auto-increments per activity
  - `Future<ActivitySummary> finish(String id, {String? title})` — filters, computes stats, stores summary
  - `Future<ActivitySummary?> unfinished()` — the activity with `endedAt == null`, if any
  - `Stream<List<ActivitySummary>> watchHistory()` newest first
  - `Future<List<TrackPoint>> points(String id)`
  - `Future<void> delete(String id)`
  - `Future<void> setSyncState(String id, SyncState s)`; `Future<List<ActivitySummary>> pendingSync()`
  - `class ActivitySummary` mirrors spec §6 `Activity`; default title `"Morning Run"` style from local start hour (5–11 Morning, 12–16 Afternoon, 17–20 Evening, else Night) + sport noun

- [ ] **Step 1: Write failing tests:** start→append 3 points→`points(id)` returns them in order; `unfinished()` returns it before `finish` and null after; `finish` stores distance from `computeStats`; default title for 07:00 run is `"Morning Run"`; `watchHistory` emits newest first; `delete` removes points too.
- [ ] **Step 2:** Run `dart run build_runner build` then `flutter test test/data` — FAIL.
- [ ] **Step 3:** Implement tables and repository.
- [ ] **Step 4:** Run `flutter test test/data` — PASS.
- [ ] **Step 5:** Commit `feat(data): drift db and activity repository`.

### Task 5: Recorder state machine, location source and permissions

**Files:**
- Create: `lib/recording/location_source.dart`, `lib/recording/recorder.dart`, `lib/recording/permissions.dart`
- Modify: `android/app/src/main/AndroidManifest.xml` — `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`, `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_LOCATION`, `POST_NOTIFICATIONS`, `WAKE_LOCK`
- Test: `test/recording/recorder_test.dart`, `test/recording/permissions_test.dart`

**Interfaces:**
- Consumes: `ActivityRepository`, `AutoPauseDetector`, `TrackPoint`, `Sport`
- Produces:
  - `abstract class LocationSource { Stream<TrackPoint> positions(); Stream<LocationProblem> problems(); }` with `enum LocationProblem { permissionRevoked, serviceDisabled }`
  - `class GeolocatorLocationSource implements LocationSource` — `AndroidSettings(accuracy: best, distanceFilter: 0, intervalDuration: 1 s, foregroundNotificationConfig: title "Recording activity", text "OpenPace is tracking your workout", enableWakeLock: true)`
  - `enum RecorderState { idle, recording, autoPaused, paused, problem }`
  - `class Recorder extends ChangeNotifier { Recorder(ActivityRepository, LocationSource); Future<void> start(Sport); void pause(); void resume(); Future<ActivitySummary> stop({String? title}); Future<void> resumeUnfinished(); RecorderState state; LocationProblem? problem; TrackStats live; }` — every accepted point goes straight to `appendPoint`; live stats recomputed at most once per second
  - `class LocationPermissionGate { Future<PermissionOutcome> ensure(); }` → `granted | denied | permanentlyDenied | serviceOff`, requests fine location then notifications (API 33+)

- [ ] **Step 1: Write failing tests** with a `FakeLocationSource` (StreamControllers) and in-memory repo:
  - start → 5 points → repo `points` has 5 rows before `stop` is called (crash safety, Review Focus 1)
  - new `Recorder` on same repo, `resumeUnfinished()` continues the same activity id and appends new points
  - emitting `LocationProblem.permissionRevoked` → `state == problem`, no exception, points so far kept (Review Focus 3)
  - manual `pause()` ignores incoming points; `resume()` accepts again
  - autopause transitions to `autoPaused` and back
  - permission gate: fake handler returning permanentlyDenied → outcome `permanentlyDenied`
- [ ] **Step 2:** Run `flutter test test/recording` — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run `flutter test test/recording` — PASS.
- [ ] **Step 5:** Manual device check: start a run, lock screen 5 min, notification visible, points keep arriving; `adb shell am kill in.co.thevibecoder.openpace`, relaunch → resume prompt shows the activity.
- [ ] **Step 6:** Commit `feat(recording): recorder, location source, permissions`.

### Task 6: Recording screen

**Files:**
- Create: `lib/ui/record_screen.dart`, `lib/ui/providers.dart`
- Test: `test/ui/record_screen_test.dart`

**Interfaces:**
- Consumes: `Recorder`, `LocationPermissionGate`, `format*`
- Produces: `RecordScreen` route `/record`; providers `repositoryProvider`, `recorderProvider`, `locationSourceProvider` (overridable in tests)

- [ ] **Step 1: Write failing widget tests** (fake recorder): sport chips Run/Ride/Walk/Hike; tapping Start calls `start(Sport.run)`; while recording shows big time, distance, pace (speed for Ride), current split; Pause/Resume toggle; Finish asks "Save activity?" with Save / Discard; `state == problem` shows banner "Location is off — recording paused"; on launch with an unfinished activity shows "Resume your Run from 07:02?" with Resume / Save / Discard.
- [ ] **Step 2:** Run `flutter test test/ui/record_screen_test.dart` — FAIL.
- [ ] **Step 3:** Implement.
- [ ] **Step 4:** Run — PASS.
- [ ] **Step 5:** Commit `feat(ui): recording screen`.

### Task 7: History screen

**Files:**
- Create: `lib/ui/history_screen.dart`, `lib/domain/weekly.dart`
- Test: `test/domain/weekly_test.dart`, `test/ui/history_screen_test.dart`

**Interfaces:**
- Consumes: `ActivityRepository.watchHistory`
- Produces: `WeeklyTotals weeklyTotals(List<ActivitySummary> items, DateTime now)` (Monday-start ISO week, local time) with `distanceMeters`, `movingSeconds`, `count` per sport; `HistoryScreen` route `/`

- [ ] **Step 1: Write failing tests:** weekly totals ignore last week's activity; sum this week's two runs; history list shows title, date, distance, time, pace; empty state text "No activities yet — tap Record to start".
- [ ] **Step 2:** Run tests — FAIL. **Step 3:** Implement. **Step 4:** Run — PASS.
- [ ] **Step 5:** Commit `feat(ui): history and weekly totals`.

### Task 8: Activity detail (map, splits, charts)

**Files:**
- Create: `lib/ui/activity_screen.dart`, `lib/domain/downsample.dart`
- Test: `test/domain/downsample_test.dart`, `test/ui/activity_screen_test.dart`

**Interfaces:**
- Consumes: `ActivityRepository.points`, `computeSplits` (the owner always sees the raw track)
- Produces: `List<T> downsample<T>(List<T> items, int maxPoints)` (keeps first and last, even stride); `ActivityScreen(activityId)` route `/activity/:id`

- [ ] **Step 1: Write failing tests:** `downsample` of 30,000 items to 500 returns 500 with first/last preserved; widget test with 30,000 fake points renders splits table and both charts within one `pumpAndSettle` (map replaced by a stub via provider) and charts receive ≤500 points (Review Focus 4); title editable; Delete asks for confirmation.
- [ ] **Step 2:** FAIL. **Step 3:** Implement — map: `MaplibreMap(styleString: 'https://tiles.openfreemap.org/styles/liberty')`, polyline line layer in `#2C5BF6`, camera fit to bounds with 40 px padding. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(ui): activity detail`.

### Task 9: GPX export and import

**Files:**
- Create: `lib/io/gpx.dart`
- Test: `test/io/gpx_test.dart`

**Interfaces:**
- Consumes: `TrackPoint`, `ActivitySummary` (Task 10 later routes exports through `applyPrivacyZones`)
- Produces: `String exportGpx(ActivitySummary a, List<TrackPoint> pts)` (GPX 1.1, creator `"OpenPace"`, `<type>` = sport name); `ImportedActivity importGpx(String xml)` → `{Sport sport, List<TrackPoint> points}` (sport from `<type>`, default run)

- [ ] **Step 1: Write failing tests:** export→import round trip keeps point count, lat/lng to 6 decimals, times to the second; import of a GPX without elevation works; malformed XML throws `FormatException`.
- [ ] **Step 2:** FAIL. **Step 3:** Implement with package `gpx`; share sheet via `share_plus` from the detail screen menu "Export GPX". **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat(io): GPX export/import`.

### Task 10: Privacy zones

**Files:**
- Create: `lib/domain/privacy_zone.dart`, `lib/ui/settings_screen.dart`
- Modify: `lib/data/db.dart` (PrivacyZones table), `lib/data/activity_repository.dart` (`zones()`, `addZone()`, `removeZone()`)
- Test: `test/domain/privacy_zone_test.dart`

**Interfaces:**
- Produces: `class PrivacyZone { id, lat, lng, radiusMeters }`; `List<TrackPoint> applyPrivacyZones(List<TrackPoint> pts, List<PrivacyZone> zones)` — removes every point within any zone's radius

- [ ] **Step 1: Write failing tests:** points inside a 200 m zone at the start are removed, outside kept; no zones → unchanged; GPX export (Task 9) uses filtered points.
- [ ] **Step 2:** FAIL. **Step 3:** Implement; settings lets the user add a zone at the current location with radius 200/400/800/1600 m. **Step 4:** PASS.
- [ ] **Step 5:** Commit `feat: privacy zones`.

### Task 11: Account, cloud sync and account deletion

**Files:**
- Create: `lib/sync/track_codec.dart`, `lib/sync/sync_service.dart`, `functions/src/index.ts`, `firestore.rules`, `storage.rules`
- Modify: `lib/main.dart` (Firebase init), `lib/ui/settings_screen.dart` (Sign in with Google, Delete account)
- Test: `test/sync/track_codec_test.dart`, `test/sync/sync_service_test.dart`, `functions/test/deleteAccount.test.ts` (emulator)

**Interfaces:**
- Consumes: `ActivityRepository.pendingSync/setSyncState/points`, `applyPrivacyZones`
- Produces:
  - `List<int> encodeTrack(List<TrackPoint> pts)` (gzip JSON `{v:1, poly, t[], ele[]}`; polyline precision 5) / `List<TrackPoint> decodeTrack(List<int> bytes)`
  - `class SyncService { SyncService(ActivityRepository, CloudStore, Connectivity); Future<void> syncPending(); }` with `abstract class CloudStore { Future<void> putSummary(String uid, ActivitySummary s); Future<void> putTrack(String uid, String id, List<int> bytes); }`
  - Callable `deleteAccount` — deletes `users/{uid}` recursively, `tracks/{uid}/*`, then the Auth user
  - Rules: users read/write only `users/{uid}/**` and `tracks/{uid}/**` where `request.auth.uid == uid`

- [ ] **Step 1: Write failing tests:** codec round trip within 1e-5 degrees; `syncPending` uploads each pending activity once and marks `synced`; offline (fake connectivity) leaves `local`; a failed upload marks `failed` and retries next call; restart (new SyncService, same repo) does not double-upload a `synced` activity (Review Focus 5); functions test: after `deleteAccount` the user's docs and tracks are gone.
- [ ] **Step 2:** Run `flutter test test/sync` and `cd functions && npm test` — FAIL.
- [ ] **Step 3:** Implement; trigger `syncPending` on app start, on connectivity regained and after `finish`. Initialise Crashlytics in `main.dart` (release builds only) per spec §7.
- [ ] **Step 4:** Run both — PASS.
- [ ] **Step 5:** Deploy rules and functions to the Firebase project `openpace-tvc`: `firebase deploy --only firestore:rules,storage,functions`.
- [ ] **Step 6:** Commit `feat(sync): cloud backup, rules, account deletion`.

### Task 12: Release to Play internal testing

**Files:**
- Modify (apps-infra): `apps/openpace/app.json` (privacy flags and `dataCollected` per spec §7, `testUrl` after the first release), `shared/shared.json` (third-party `openfreemap`: name "OpenFreeMap / OpenStreetMap", purpose "Map tiles", policyUrl `https://openfreemap.org/`), `apps/openpace/icon.png` (512×512), `apps/openpace/listing/en-US/*.txt`

- [ ] **Step 1:** `./tvc check` passes; `./tvc policy check` returns 200 for `/apps/openpace/privacy` and `/delete-account` after deploy.
- [ ] **Step 2:** Play Console (web): create app "OpenPace", package `in.co.thevibecoder.openpace`; App content: privacy policy URL, data deletion URL, Data safety per spec §7, content rating, target audience 13+, foreground service declaration "location — user-started workout recording"; upload the first AAB to Internal testing by hand.
- [ ] **Step 3:** `./tvc play openpace check` succeeds; `./tvc listing push openpace --commit`; `./tvc sync openpace` shows status `internal`.
- [ ] **Step 4:** Field test: 3 runs, 1 ride, 1 walk on two devices; 5 km measured course within 2%; kill/reboot test keeps the activity (spec §8).
- [ ] **Step 5:** Commit apps-infra `Release OpenPace to internal testing`.
