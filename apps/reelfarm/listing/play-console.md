# Reelfarm: Play Console answers

Package `in.co.thevibecoder.reelfarm` · Trusted Web Activity of https://reelfarm.thevibecoder.co.in · category Video Players & Editors · free · no ads · English.
Text: `en-US/title.txt`, `short.txt`, `full.txt`. Graphics (feature 1024x500, 512 icon, 4+ phone screenshots) must be captured from a signed-in session; not done yet.

## App content

| Form | Answer |
|---|---|
| Privacy policy | https://www.thevibecoder.co.in/apps/reelfarm/privacy (page must exist before submitting) |
| App access | Restricted. Needs a demo Google/email login on the allowlist, or sign-ups opened (owner decision pending on TVC-80). |
| Ads | No ads |
| Content rating | IARC "Utility, productivity, communication or other"; app produces AI-generated video, so answer the user-generated/AI content question honestly |
| Target audience | 18 and over |
| Financial features | None (no payments in app; revisit before any paid plan, Play billing applies) |
| Account deletion | In-app Settings; web URL page must exist |

## Data safety
Collects: name and email (account), user-created content (videos, scripts, settings). Shares: no. Encrypted in transit: yes. Deletion: yes. Matches `app.json`.

## Release
Build: `reelfarm-android` project (twa-manifest.json in the Reelfarm repo `android/`). First AAB uploaded by hand to internal testing; then read the Play app-signing SHA-256 (Setup -> App signing), set it as `ANDROID_CERT_SHA256` on the web app, deploy once. Closed testing: 12 testers x 14 days before production.
