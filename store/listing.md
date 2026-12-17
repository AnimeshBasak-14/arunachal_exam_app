# Play Store listing

Copy for Play Console. Images are in `store/images/`.

**App name (30 max):** Dawnlit: APPSC & APSSB prep

**Short description (80 max):** Previous papers, mock tests and Arunachal GK for APPSC and APSSB exams. Free.

**Full description**

Dawnlit helps you prepare for APPSC and APSSB recruitment exams, a little every day.

PAPERS AND MOCK TESTS
Sit previous year papers and mock tests with a timer, negative marking, review flags and a question palette. If a call comes in or your battery dies, your answers are kept and you continue where you stopped. Study mode shows the answer as soon as you choose.

ARUNACHAL GK
Read chapters on the districts, tribes, festivals, rivers, history and people of the state, with photos and key facts. Find places on the GK map.

SHORT REVISION
Quiz cards on Arunachal, polity, history, geography, grammar and vocabulary. Save the ones you want to see again.

YOUR SYLLABUS AND PLAN
Choose your exam, tick off topics as you finish them and set a daily target. Turn on a reminder only if you want one.

AI TUTOR
Ask about anything in your syllabus, by typing, speaking or sending a photo of a question. Tutor answers can be wrong, so confirm important facts.

Look around without an account. Tests, scores and the tutor need a free one. No ads.

Dawnlit is an independent study app by ZAP. It is not affiliated with, endorsed by, or acting for APPSC, APSSB or the Government of Arunachal Pradesh. Confirm dates, syllabus and rules with the official recruiting board: appsc.gov.in and apssb.nic.in.

## Images

| File | Use |
| --- | --- |
| `images/icon-512.png` | App icon |
| `images/feature-graphic.png` | Feature graphic, 1024 x 500 |
| `images/1-home.png` to `5-syllabus.png` | Phone screenshots, 1080 x 1920 |

They are real app screens with sample data. To rebuild after a design change:

```
flutter test --tags screenshots --run-skipped --update-goldens test/screenshots/store_screens_test.dart
cp test/screenshots/goldens/store_home.png store/src/home.png   # same for test, study, learn, syllabus
node store/src/compose.mjs
```

## Data safety form

Answers that match the privacy policy:

- Collected and linked to the user: name, email, phone (optional), city (optional), photo (optional), test results.
- Collected: crash logs, performance data, app interactions, device or other IDs (Firebase installation ID).
- Processed to provide the tutor: messages and photos the student sends. Sent to Google Gemini.
- Encrypted in transit: yes. Users can request deletion: yes, in the app.
- Ads: none. Data sold: none.
