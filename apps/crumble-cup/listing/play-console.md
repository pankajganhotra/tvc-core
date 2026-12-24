# Crumble Cup: Play Console answers

Package `in.co.thevibecoder.crumblecup` · Game, Arcade · free, with ads and one-time purchases · English (en-US).
Text: `en-US/title.txt`, `short.txt`, `full.txt`. Graphics: `graphics/icon-512.png`, `graphics/feature.png`, `graphics/01-play.png` to `05-doughnuts.png` (1080×1920, the real app; prices shown are the ones below).

Everything marked **owner** is a declaration or a money setting. The answers are drafts to read and confirm, not filed.

## 1. Create app (owner: the two ticks are legal declarations)

Name `Crumble Cup` · en-US · Game · Free · tick Developer Program Policies · tick US export laws.

## 2. App content (owner)

| Form | Drafted answer |
|---|---|
| Privacy policy | https://crumble-cup.vercel.app/privacy.html |
| App access | All functionality is available without special access |
| Ads | Yes, contains ads |
| Content rating | IARC, category Game. Violence, fear, sex, language, drugs, gambling, simulated gambling: No. Users interact or share content: No. Shares location: No. **Digital purchases: Yes** (no random items). Expect Everyone / PEGI 3 |
| Target audience | 13 to 15, 16 to 17, 18 and over. Not under 13. "Could it appeal to children?" The honest answer is likely yes for cookies and bright art, so expect Google to review this; do not add under-13 ages, because that brings the Families ads rules |
| Advertising ID | Yes, used for advertising or marketing (the ads SDK) |
| News, government, health, financial features | No / none |

## 3. Data safety (owner)

Collects or shares data: **yes**, all through the Google ads SDK. Encrypted in transit: yes. Account creation: none, so no deletion link is needed.

| Data type | Collected | Shared | Why |
|---|---|---|---|
| Approximate location (from the IP address) | yes | yes | Advertising, analytics, fraud prevention |
| App interactions | yes | yes | Advertising, analytics, fraud prevention |
| Crash logs, diagnostics | yes | yes | Advertising, analytics, fraud prevention |
| Device or other IDs | yes | yes | Advertising, analytics, fraud prevention |

Name, picture and owned items stay on the phone: not collected. If the player signs in to Google Play Games (optional), their player ID and best score go to Google: declare User IDs and Other in-app activity as collected, optional, for app functionality. Purchase history: Google Play processes payments and the app only reads what the account owns on the device, so not collected. Compare with Google's current ads SDK data disclosure before filing.

## 4. Products (Monetise > One-time products; needs a payments profile and a bundle with billing uploaded first)

Ids are permanent. Prices are suggestions for the owner to set.

| Product id | Name | Description | Suggested price |
|---|---|---|---|
| `remove_ads` | Remove ads | No more ads between runs. | ₹149 |
| `cup_glass` | Cutting glass | The ribbed tea-stall glass. | ₹89 |
| `cup_chintz` | Chintz cup | White porcelain with printed garden flowers. | ₹89 |
| `cup_copper` | Hammered copper cup | Beaten copper with a brass handle. | ₹89 |
| `set_doughnuts` | Doughnuts | Six doughnuts in place of the cookies. | ₹99 |
| `set_mithai` | Mithai | Ladoo, gulab jamun, kaju katli, barfi, jalebi and a gold ladoo. | ₹99 |
| `room_garden` | Pond garden | A pavilion across the water. | ₹99 |
| `room_city` | City lights | The skyline after dark. | ₹99 |

All non-consumable: do not enable multi-quantity.

## 5. AdMob (owner)

Create the Android app and two units (Rewarded, Interstitial), and in Privacy & messaging publish the European regulations message for it. Then replace Google's test ids: `app/lib/ads.dart` (two units) and `APPLICATION_ID` in `AndroidManifest.xml`. Until then the game shows only Google's test ads and earns nothing. The developer site must also serve `app-ads.txt`.

## 6. Trader status (owner)

The account is declared non-trader. An app that sells items and shows ads normally makes the developer a trader for EU users. Review it before selling there; the deadline in Play Console is 1 February 2027.

## 7. Testing and production

Personal accounts created after 13 November 2023 must run a closed test with at least 12 testers opted in for 14 days in a row before they can ask for production. An organization account is exempt; the plan is the D-U-N-S route (TVC-79), and the owner said on 23 December 2026 not to recruit testers.
