# Shagun Lifafa: Play Console answers

Package `in.co.thevibecoder.lifafa` · category Lifestyle · free · no ads · English.
Graphics: `graphics/feature.png` (1024×500), phone screenshots `graphics/01..03_*.png` (1080×1920).
Text: `en-US/title.txt`, `short.txt`, `full.txt`.

## App content

| Form | Answer |
|---|---|
| Privacy policy | https://www.thevibecoder.co.in/apps/lifafa/privacy |
| App access | Some functionality is restricted → "Sign in with any Google account on the first screen. To see a live guest page without signing in, open https://www.thevibecoder.co.in/lifafa/DEM0WED01." |
| Ads | No ads |
| Content rating | IARC questionnaire, category "Utility, productivity, communication or other": no violence, sex, language, drugs, gambling; users share a link and QR code (not chat); no location sharing; no purchases. Expect Everyone / PEGI 3 / IARC 3+. |
| Target audience | 18 and over (couples organising their own wedding or housewarming) |
| News app | No |
| Government app | No |
| Financial features | **Your call.** The app never holds, moves or processes money; its Pay button opens the guest's own UPI app with the couple's UPI ID filled in. My read is "My app doesn't provide any financial features"; if Play pushes back, the closest listed option is Payments → "Mobile payments and digital wallets" with a note that payment happens in third-party UPI apps. |
| Account deletion | In-app: Your celebrations → account icon → Delete account (deletes every wishlist, goal, register entry and guest page, then the sign-in). Web: https://www.thevibecoder.co.in/apps/lifafa/delete-account |

## Data safety

Collects data: yes. Shares data: the couple's UPI ID and goal progress are shown on their public guest page by the couple's choice (user-initiated, so Play does not count it as sharing). Encrypted in transit: yes. Users can request deletion: yes.

| Data type (Play's name) | Collected | Optional | Purpose |
|---|---|---|---|
| Personal info → Name, Email address | yes | no | Account management |
| Financial info → Other financial info (UPI ID; guest names and amounts the couple records) | yes | no | App functionality |
| App activity → Other user-generated content (events, goals) | yes | no | App functionality |
| App info and performance | no (no analytics, no crash reporting) | | |

## Release

Internal testing first (`./tvc release lifafa --aab app/build/app/outputs/bundle/release/app-release.aab`, track internal), then closed testing. Personal developer accounts need 12 testers opted in for 14 days before production.
After creating the app, enrol in Play App Signing and add its SHA-1/SHA-256 (Setup → App signing) to Firebase project `tvc-lifafa`, or Google sign-in fails in Play-installed builds.
