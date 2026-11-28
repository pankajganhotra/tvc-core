# PlateWise: Play Console answers

Package `in.co.thevibecoder.platewise` · category Health & Fitness · free · no ads · English.
Graphics: `graphics/feature.png` (1024×500), phone screenshots `graphics/01..04_*.png` (1080×1920).
Text: `en-US/title.txt`, `short.txt`, `full.txt`.

## App content

| Form | Answer |
|---|---|
| Privacy policy | https://www.thevibecoder.co.in/apps/platewise/privacy |
| App access | Some functionality is restricted → "Sign in with any Google account on the first screen. No other credentials needed." |
| Ads | No ads |
| Content rating | IARC questionnaire, category "Utility, productivity, communication or other": no violence, sex, language, drugs, gambling; no user-to-user sharing; no location sharing; no purchases. Expect Everyone / PEGI 3 / IARC 3+. |
| Target audience | 18 and over (the app sets calorie targets; it withholds them for under 18, but it's not built for children) |
| News app | No |
| Government app | No |
| Financial features | My app doesn't provide any financial features |
| Health apps | Declare: "Nutrition and weight management" / "Diet and fitness tracking". Not a medical device; the app says estimates are not medical advice. |
| Account deletion | In-app: Settings → Delete account. Web: https://www.thevibecoder.co.in/apps/platewise/delete-account |

## Data safety

Collects data: yes. Shares data: no (Gemini processes photos as a service provider on PlateWise's behalf, which Play does not count as sharing). Encrypted in transit: yes (Firebase TLS). Users can request deletion: yes.

| Data type (Play's name) | Collected | Optional | Ephemeral | Purpose |
|---|---|---|---|---|
| Personal info → Name, Email address | yes | no | no | Account management |
| Health and fitness → Health info (sex, birth year, height, weight, goal weight) | yes | no | no | App functionality |
| Health and fitness → Fitness info (food log, calories, protein) | yes | no | no | App functionality |
| Photos and videos → Photos (meal photos) | yes | yes | **yes**: sent to Gemini to read the food, not stored | App functionality |
| App activity → Other user-generated content (typed meal descriptions) | yes | yes | yes | App functionality |
| App info and performance | no (no analytics, no crash reporting) | | | |

## Release

Internal testing first (`./tvc release platewise --aab app/build/app/outputs/bundle/release/app-release.aab`, track internal), then closed testing. Personal developer accounts need 12 testers opted in for 14 days before production.
After creating the app, enrol in Play App Signing and add its SHA-1/SHA-256 (Setup → App signing) to Firebase project `tvc-platewise`, or Google sign-in fails in Play-installed builds.
