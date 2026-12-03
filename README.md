# TVC apps infra

Apps console for **TVC - TheVibeCoder**: one repo holds every app's config, its policy
pages on **www.thevibecoder.co.in**, signing-key records, Play Console automation, KPIs and
CI/CD.

| What | Where |
| --- | --- |
| Shared identity, contact email, AdMob, tester groups, third-party catalog | `shared/shared.json` |
| One folder per app (config, store listing, KPIs, release log, icon) | `apps/<slug>/` |
| Public site, policy pages, admin dashboard | separate repo `pankajganhotra/tvc-site` (reads this registry at build time) |
| CLI | `./tvc` → `tools/tvc.py` (Python stdlib) + `tools/play.py` |
| CI/CD | `.github/workflows/` |
| Templates for app repos | `templates/` |

All contact, support and privacy email is **support@thevibecoder.co.in** (`developer.supportEmail`).

## Public URLs per app

```
https://www.thevibecoder.co.in/apps/<slug>                  landing page
https://www.thevibecoder.co.in/apps/<slug>/privacy          → Play Console: Privacy policy
https://www.thevibecoder.co.in/apps/<slug>/delete-account   → Play Console: Data deletion URL
https://www.thevibecoder.co.in/apps/<slug>/terms
https://www.thevibecoder.co.in/apps/<slug>/support
https://<slug>.thevibecoder.co.in                           optional subdomain (web.subdomain: true)
https://www.thevibecoder.co.in/app-ads.txt                  AdMob verification (shared ads.admobPublisherId)
https://www.thevibecoder.co.in/.well-known/assetlinks.json  Android App Links (apps with appLinks: true)
https://www.thevibecoder.co.in/admin                        dashboard (basic auth)
```

Policy text is generated from each app's `privacy` flags (`accounts`, `ads`, `analytics`,
`crashReporting`, `purchases`, `childDirected`, `dataCollected`, `thirdParties`). Have the
generated policy reviewed for your situation; set `developer.address` and
`developer.governingLaw` in `shared/shared.json`.

## Add a new app

```sh
./tvc new habit-tracker --name "Habit Tracker" --tagline "Tiny habits, daily"
# edit apps/habit-tracker/app.json (privacy flags, thirdParties), add icon.png (512x512)
./tvc keys gen habit-tracker          # upload keystore; fingerprints → app.json
./tvc check                           # schema + readiness
git commit -am "add habit-tracker" && git push   # Vercel publishes the policy pages
```

### Adopt an existing project

```sh
./tvc import ~/Projects/my_app --name "My App"     # reads pubspec + gradle, keeps the existing applicationId
./tvc keys import my-app --props ~/Projects/my_app/android/key.properties   # existing upload key → ~/.tvc + Keychain
./tvc listing pull my-app && ./tvc sync my-app     # store text + track status/releases from Play
```

`import` drafts the privacy flags from the SDKs it finds (Firebase, Ads, billing, …) — always
review `privacy` in `app.json`, especially for apps that upload data to your own backend.
Never regenerate a key for an app already on Play; `keys import` checks the fingerprint.

### Naming convention

| Thing | Casing | Example |
| --- | --- | --- |
| Folder / slug / URL | kebab-case | `kafila-run`, `settle-up` |
| Display name (Play title, launcher label, site) | Title Case, acronyms upper | `Kafila Run`, `KYC Track` |
| New applicationIds | lowercase reverse domain | `in.co.thevibecoder.habittracker` |

`./tvc check` rejects names that aren't Title Case. Existing published applicationIds stay
as they are (they can never change).

Then in the Play Console web UI (the API cannot do these): **Create app**, paste the privacy
and deletion URLs under *App content*, fill the content rating / target audience / data
safety forms, and upload the **first** AAB by hand. Everything after that runs through `tvc`
or CI.

## Signing keys

- `./tvc keys gen <slug>` creates `~/.tvc/keys/<slug>/upload-keystore.p12` (RSA 4096, PKCS12)
  with a random password stored in the macOS Keychain (service `tvc-android-signing`).
  Only public SHA-1/SHA-256 fingerprints are committed.
- **Back up `~/.tvc/keys`** (encrypted drive or password manager). Losing an upload key means
  a Play Console upload-key reset (`./tvc keys pem <slug>` exports the public cert for that).
- Use Play App Signing (default for new apps). Record Google's app-signing SHA-256 for App
  Links: `./tvc keys app-signing <slug> AB:CD:…` (Play Console → Test and release → App integrity).
- Local release builds: `./tvc keys props <slug> ../my-app/android`, then paste
  `templates/android/signing.gradle.kts` into the app's Gradle file.

## One Play account for everything

All TVC apps live in **one** Google Play developer account (your existing personal one),
presented publicly as **TVC - TheVibeCoder**. One service account (`~/.tvc/play-service-account.json`)
manages every app; every upload key lives in `~/.tvc/keys/<slug>/` with its password in the
Keychain. Back them all up with `./tvc keys backup` (passphrase-encrypted, includes passwords).

Play Console web UI, once:

1. **Settings → Developer account → Account details**: developer name `TVC - TheVibeCoder`,
   website `https://www.thevibecoder.co.in`, contact email `support@thevibecoder.co.in`.
2. **Users and permissions** → the service account → **Account permissions** (not per-app),
   so new apps are covered automatically: View app information, Release to testing tracks,
   Release to production, Manage store presence, View financial data.
3. Apps in another developer account (e.g. Settle Up): **App → Transfer app** request from
   that account into this one, or invite the same service account there.

A second developer account is not needed; it would mean a new fee, a new identity
verification, and app transfers.

## Email: support@thevibecoder.co.in

DNS is at GoDaddy and the MX record currently points at the website, so mail to the domain
bounces. Free forwarding to your inbox, e.g. ImprovMX: add MX `mx1.improvmx.com` (10) and
`mx2.improvmx.com` (20) plus TXT `v=spf1 include:spf.improvmx.com ~all`, and forward
`support@` → your Gmail. Verify with a test mail before pushing it to Play
(`./tvc listing push <slug> --commit`).

## Play Console access (once)

1. Google Cloud console → enable **Google Play Android Developer API** and **Google Play Developer Reporting API**.
2. Create a service account → JSON key → save as `~/.tvc/play-service-account.json`, `chmod 600`.
3. Play Console → Users and permissions → invite the service-account email; grant app access
   (releases, store presence, *View app information*; *View financial data* for installs reports).
4. For install stats set `playConsole.statsBucket` (Play Console → Download reports → copy the
   `pubsite_prod_rev_…` bucket id).
5. `./tvc doctor` then `./tvc play <slug> check`.

## Firebase setup without the console

Needs `FIREBASE_TOKEN` (`firebase login:ci`; never printed). Free Spark tier only; no billing or delete calls.
Every command is a **dry run** until `--apply`, and safe to re-run. The Firebase project is `tvc-<slug>`
(override with `"firebase": {"projectId": "…"}` in `app.json`).

| Command | What it does |
|---|---|
| `./tvc play <slug> shas [--apply]` | Reads the Play **app-signing** SHA-1/256 (Play API `generatedApks`; SHA-256 from the API, SHA-1 from the generated universal APK's certificate) and records them as `signing.appSigningKeySha1/Sha256`. Prints "needs PLAY_SERVICE_ACCOUNT_JSON" until the Play service account exists. By hand: `./tvc keys app-signing <slug> <SHA-256> --sha1 <SHA-1>`. |
| `./tvc firebase add-shas <slug> [--apply]` | Adds debug + upload + Play app-signing SHAs to the Firebase Android app; skips any already present. |
| `./tvc firebase sync-config <slug> [--apply] [--repo-dir D] [--out F]` | Writes `google-services.json` into the app repo (finds the existing one under `~/Projects/<repo>`); shows new / identical / differs first. |
| `./tvc firebase auth-google <slug> [--apply]` | Enables the Google sign-in provider through Identity Toolkit `defaultSupportedIdpConfigs` (free; `initializeAuth` needs billing and is not used). Needs the project's web OAuth client: id from `google-services.json` (client_type 3) and secret in `TVC_GOOGLE_WEB_CLIENT_SECRET`. No-op if already enabled. |

Order for a new app: first Play upload → `play <slug> shas --apply` → `firebase auth-google` → `firebase add-shas`
→ `firebase sync-config`. The auto-created web client only appears once the provider is enabled the first time, so a brand-new
project may still need that one console click; `auth-google` says so instead of guessing. It has been verified read-only
against PlateWise and Lifafa (both already enabled) but not on a new project.

## Day-to-day

```sh
./tvc list
./tvc release <slug> --aab build/app-release.aab --notes "Bug fixes"   # dry run → internal
./tvc release <slug> --aab … --commit                                   # really upload; logs releases.json
./tvc play <slug> promote --from internal --to alpha --status completed --commit
./tvc testers <slug> --track alpha --commit       # shared playConsole.testerGroups
./tvc listing push <slug> --commit                # apps/<slug>/listing/en-US/*.txt + contact details
./tvc play <slug> reviews
./tvc kpi pull                                     # reviews, crash/ANR, installs → kpis.json
./tvc policy check                                 # every policy URL returns 200
./tvc domains <slug> [--project <vercel-project>]  # <slug>.thevibecoder.co.in
```

Every Play mutation is a dry run (edit validated by Google, then discarded) until `--commit`.
Production releases also need `--yes`.

## Free assets

`shared/assets.json` is a catalog of free packs safe for commercial apps (Kenney, Quaternius,
Poly Haven: CC0; Mixamo: Adobe terms). Downloads are cached in `~/.tvc/assets/`, never in this repo.

```sh
./tvc assets list [--kind 2d|3d|ui|audio|font] [--tag runner]
./tvc assets fetch kenney-puzzle-pack-1 polyhaven:asphalt_02 --res 2k
./tvc assets use <slug> kenney-impact-sounds --glob '*impact*'   # → <localPath>/assets/vendor/<id>/ + CREDITS.md
./tvc assets add-local quaternius-base-characters ~/Downloads/pack.zip   # manual (Drive) downloads
```

`use` keeps the pack's license file, writes one line per pack into the app's `CREDITS.md`, and for
Flutter projects prints the folders to add under `flutter: assets:`.

## Deployments & CI/CD

**Site (Vercel).** Config in `vercel.ts` (apex → www redirect, security headers).
One-time setup:

```sh
npm i -g vercel@latest
vercel link                      # create project "thevibecoder-co-in"
vercel git connect               # previews per PR, production on main
vercel domains add thevibecoder.co.in
vercel domains add www.thevibecoder.co.in
vercel domains add '*.thevibecoder.co.in'   # app subdomains; needs Vercel nameservers
vercel env add ADMIN_PASSWORD production    # dashboard login (user: tvc, or set ADMIN_USER)
```

At your DNS registrar either switch nameservers to Vercel (`ns1.vercel-dns.com`,
`ns2.vercel-dns.com`, required for the wildcard) or add `A @ 76.76.21.21` and
`CNAME www cname.vercel-dns.com`.

**Homepage takeover from folio.** This site's `/` is the TVC studio homepage (copy in
`src/content/studio.ts`, carried over from `~/Projects/folio`). Folio keeps its client portal
and billing. To switch: in Vercel move `thevibecoder.co.in` + `www` from project `folio` to
this project, and add `portal.thevibecoder.co.in` to `folio` (update its `NEXTAUTH_URL` and
`NEXT_PUBLIC_APP_URL`, and the Google OAuth redirect URI).

**Other web projects** (an app's own marketing site or web app): deploy it as its own Vercel
project, then `./tvc domains <slug> --project <name>` puts it on `<slug>.thevibecoder.co.in`.

**Workflows**

| Workflow | Trigger | Does |
| --- | --- | --- |
| `ci.yml` | PR, push to main | registry validation, typecheck, CLI smoke test, blocks committed keys |
| `redeploy-site.yml` | registry change on main | calls the tvc-site Vercel deploy hook (secret `VERCEL_DEPLOY_HOOK`) |
| `kpis.yml` | daily 03:30 UTC, manual | pulls KPIs, commits `kpis.json` → redeploys dashboard. Secret: `TVC_PLAY_SERVICE_ACCOUNT_JSON` |
| `android-release.yml` | called by app repos | Flutter/Gradle build → sign → upload AAB to a Play track |
| `flutter-ci.yml` | called by app repos (PR, main) | `flutter analyze` + `flutter test` |
| `flutter-web-deploy.yml` | called by app repos (PR, main) | `flutter build web` → Vercel preview (PR) / production (main). Secret `VERCEL_TOKEN` |
| `flutter-e2e.yml` | called by app repos (PR, main) | `integration_test/` on an Android emulator against Firebase Auth + Firestore emulators (`demo-*` project) |

App repos: copy `templates/app-repo/.github/workflows/release.yml`, then
`./tvc keys gh-secrets <slug> --repo <owner>/<app-repo> --with-play-key`.
Tag `v1.2.3` → internal track; manual run → any track.

## Develop

```sh
pnpm install
pnpm check && pnpm exec tsc -p .
```
