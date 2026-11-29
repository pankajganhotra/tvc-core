# Settle Up: Play Console answers

Package `com.settle.up` · category Finance · free · no ads · English. Closed testing (alpha) live; versionCode 6.
Text: `en-US/title.txt`, `short.txt`, `full.txt`. Graphics (feature 1024×500, 512 icon, phone screenshots) still need to be captured from the app, which is not on this machine.

## App content

| Form | Answer |
|---|---|
| Privacy policy | https://www.thevibecoder.co.in/apps/settle-up/privacy |
| App access | Restricted → "Sign in with any Google account, or create an email account on the first screen." |
| Ads | No ads |
| Content rating | IARC "Utility, productivity, communication or other": no violence, sex, gambling or drugs; users see names of people they share a group with; no location; no purchases. |
| Target audience | 18 and over |
| Financial features | None: the app records who owes whom but doesn't move, hold or lend money |
| Account deletion | In-app: Settings → Delete account. Web: https://www.thevibecoder.co.in/apps/settle-up/delete-account |

## Data safety

Collects: email, name, device ID (push notifications), user-created content. Shares: no (Firebase acts as a service provider). Encrypted in transit: yes. Deletion: yes, in-app and web. Matches `app.json` privacy block.

## Before production (owner)
1. Upload AAB via `./tvc release settle-up --track internal --commit` (needs Play service-account key and upload keystore, neither on this host) or the CI workflow.
2. Capture 4+ phone screenshots and a feature graphic.
3. Closed-test requirement: 12+ testers for 14 days before production access.
