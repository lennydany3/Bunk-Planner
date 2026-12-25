<p align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/images/banner.png">
    <img src="docs/images/banner.gif" width="100%" alt="Bunk. A yellow road with the words: Skip DBMS today, 3 skips left. It breaks into squares and becomes a blue classroom: Go to OS today, attend 4 first.">
  </picture>
</p>

<p align="center">
  <img src="assets/images/logo.png" width="88" alt="Bunk logo, a yellow pixel B">
</p>

<h1 align="center">Bunk</h1>

<p align="center">
  <b>Can I skip this class?</b><br>
  Know in a second.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Flutter-000000?style=flat-square&logo=flutter&logoColor=F4C430" alt="Flutter">
  <img src="https://img.shields.io/badge/Android-first-F4C430?style=flat-square&logo=android&logoColor=F4C430&labelColor=000000" alt="Android first">
  <img src="https://img.shields.io/badge/works-offline-F4C430?style=flat-square&labelColor=000000" alt="Works offline">
  <img src="https://img.shields.io/badge/account-optional-3D7BFF?style=flat-square&labelColor=000000" alt="Account optional">
</p>

<p align="center">
  <a href="#screens">Screens</a> ·
  <a href="#what-it-does">What it does</a> ·
  <a href="#the-maths">The maths</a> ·
  <a href="#your-data">Your data</a> ·
  <a href="#run-it">Run it</a>
</p>

---

Your college wants 75%. You have five subjects, a two-hour lab and a train to catch on Friday.
Bunk does the counting and gives you one plain answer.

| 🟨 Yellow | 🟦 Blue |
|:--|:--|
| **You can skip.** It also says how many skips you have left. | **Go to class.** It also says how many classes bring you back to safe. |

## Screens

<table>
  <tr>
    <td width="33%"><img src="test/screens/goldens/07_today_skip.png" alt="Today: Skip DBMS today, 3 skips left"></td>
    <td width="33%"><img src="test/screens/goldens/08_today_last_one.png" alt="Today: Skip Maths once, it's your last one"></td>
    <td width="33%"><img src="test/screens/goldens/09_today_go.png" alt="Today: Go to OS today, attend 4 first"></td>
  </tr>
  <tr>
    <td align="center"><b>Skip it</b><br>3 left, enjoy the road</td>
    <td align="center"><b>Last one</b><br>use it well</td>
    <td align="center"><b>Go</b><br>sorry</td>
  </tr>
  <tr>
    <td><img src="test/screens/goldens/11_days_off_too_many.png" alt="Days off: Not Thu and Fri, Maths hits 73.3%"></td>
    <td><img src="test/screens/goldens/12_subjects.png" alt="Subjects: skips left in every subject"></td>
    <td><img src="test/screens/goldens/22_week.png" alt="Week: the whole timetable in yellow and blue"></td>
  </tr>
  <tr>
    <td align="center"><b>Days off</b><br>check before you book the train</td>
    <td align="center"><b>Subjects</b><br>skips left in each one</td>
    <td align="center"><b>Week</b><br>the whole week at a glance</td>
  </tr>
  <tr>
    <td><img src="test/screens/goldens/13_share_qr.png" alt="Share: a QR code with the timetable inside"></td>
    <td><img src="test/screens/goldens/14_profile.png" alt="Profile: 179 hours in, 44 missed"></td>
    <td><img src="test/screens/goldens/05_minimum_attendance.png" alt="Minimum attendance set to 75%"></td>
  </tr>
  <tr>
    <td align="center"><b>Share</b><br>hold it up, class is set</td>
    <td align="center"><b>Profile</b><br>one square for every hour</td>
    <td align="center"><b>Minimum</b><br>your college, your number</td>
  </tr>
</table>

<sub>These are drawn by the app itself in its screen tests, with sample data.</sub>

<details>
<summary><b>More screens</b></summary>
<br>
<table>
  <tr>
    <td width="33%"><img src="test/screens/goldens/01_onboarding_1.png" alt="Intro: Can you skip it? Know in a second."></td>
    <td width="33%"><img src="test/screens/goldens/02_onboarding_2.png" alt="Intro: Skipped too much? It warns you."></td>
    <td width="33%"><img src="test/screens/goldens/03_onboarding_3.png" alt="Intro: Going home? Check first."></td>
  </tr>
  <tr>
    <td><img src="test/screens/goldens/10_days_off_safe.png" alt="Days off: Take Thu off, you stay safe"></td>
    <td><img src="test/screens/goldens/20_fill_week.png" alt="Fill the week: Pick a subject, tap its classes"></td>
    <td><img src="test/screens/goldens/21_class_times.png" alt="Class times: When do classes run? Set it once."></td>
  </tr>
  <tr>
    <td><img src="test/screens/goldens/own_holiday.png" alt="It's a holiday, nothing counts"></td>
    <td><img src="test/screens/goldens/17_reading_photo.png" alt="Reading your photo, hold on"></td>
    <td><img src="test/screens/goldens/19_check_timetable.png" alt="Checking the classes found in a photo"></td>
  </tr>
</table>
</details>

## What it does

- **Answers for today.** Every class gets a word and a colour. Slide to skip, undo if you change your mind.
- **Plans days off.** Pick the days you want. If it's too many, it suggests the best smaller choice.
- **Counts real life.** Cancelled classes and holidays don't count. On duty counts as present.
- **Asks after class.** A notification with three buttons: Went, Skipped, Cancelled.
- **Warns you early,** when a subject gets low.
- **Shares a timetable** as a QR code, an image or a link. Your attendance is never in it.
- **Backs up,** if you sign in with Google. Everything else works without an account.
- **Reads a timetable photo.** Still being tested, so it is [off by default](#timetable-photos).

## The maths

Whole numbers only, so landing exactly on the minimum always counts as safe.
`a` hours attended, `t` hours held, `u` hours in one class, `p` your minimum:

```text
gap   = p × t − 100 × a
safe  = gap ≤ 0
skips = ⌊ ⌊−gap ÷ p⌋ ÷ u ⌋
need  = ⌈ gap ÷ ((100 − p) × u) ⌉
```

`skips` is how many classes you can miss while safe. `need` is how many bring you back when you're not.

| Subject | Attended | So far | Bunk says, at 75% |
|:--|:--|:--|:--|
| DBMS | 39 of 49 | 79.6% | 🟨 3 skips left |
| Maths | 31 of 40 | 77.5% | 🟨 last one |
| OS | 35 of 48 | 72.9% | 🟦 attend 4 first |
| ML Lab, 2 hours a class | 30 of 36 | 83.3% | 🟨 2 skips left |

It all lives in [`attendance_calculator.dart`](lib/utils/attendance_calculator.dart), as pure functions with [tests](test/utils/attendance_calculator_test.dart).
The minimum is yours to set, from 50% to 95%.

## Your data

```mermaid
flowchart LR
    app["Bunk<br>on your phone"] <--> db[("SQLite<br>source of truth")]
    app -. "only if you sign in" .-> fs[("Firestore<br>backup copy")]
    app -. "only if you send a photo" .-> w["Cloudflare Worker"] --> ai["AI that reads<br>the table"]
    app -- "timetable inside the link" --> friend["Your friend"]
```

- **The phone is the source of truth.** The app opens and works with no internet.
- **Guest data never leaves the phone,** unless you share a timetable yourself.
- **A shared timetable travels inside the link,** after the `#`. It is never stored online.
- **If you sign in, the admin can see your backup:** name, class, timetable and attendance. Guests have no backup, so nobody sees theirs.
- **Photos are not kept** by Bunk's reader. It saves only the resulting timetable, for 30 days, so the same photo isn't read twice.
- **It never asks for your college portal password.**

## Run it

You need [Flutter](https://docs.flutter.dev/get-started/install) with Dart 3.14.4 or newer, and an Android phone or emulator.

```sh
git clone https://github.com/lennydany3/Bunk-Planner.git
cd Bunk-Planner
flutter pub get
```

The Android build needs a Firebase config, which is not in the repo:

1. Create a free Firebase project with an Android app called `com.ascendry.bunkplanner`.
2. Put its `google-services.json` in `android/app/`.
3. For sign-in and backup, also turn on Google sign-in and Firestore.

```sh
flutter run                              # an empty app
flutter run --dart-define=SAMPLE=true    # debug only, with sample classes
```

Before you send a change:

```sh
dart format lib test
flutter analyze
flutter test
```

<details>
<summary><b id="timetable-photos">Timetable photos</b></summary>
<br>

The reader is a small Cloudflare Worker in [`worker/`](worker). It needs a [Groq](https://groq.com) key, which lives only in the Worker, never in the app or the repo.

To run your own, put your Firebase project id and your own KV namespace in `worker/wrangler.jsonc`, then:

```sh
cd worker
npm install
npx wrangler login
npx wrangler deploy
npx wrangler secret put GROQ_API_KEY
```

Then, from the project folder, run the app with your own Worker:

```sh
flutter run --dart-define=READER_URL=https://your-worker.workers.dev
```

Photo reading is on in every build. `--dart-define=PHOTO=false` turns it off.

Check the Worker with `npm run check` and `npm test`.

</details>

<details>
<summary><b>The website for shared timetables</b></summary>
<br>

A second, tiny entry point that shows one timetable and nothing else:

```sh
flutter build web -t lib/main_share.dart --no-web-resources-cdn
cd worker
npx wrangler deploy -c site.jsonc
```

To make the app share links to your own copy, add `--dart-define=SITE_URL=https://your-site.workers.dev`.

</details>

<details>
<summary><b>The landing page</b></summary>
<br>

A small [Next.js](https://nextjs.org) site in [`landing/`](landing), exported as plain files. It needs its own address, because the one above serves shared timetables.

```sh
cd landing
npm install
npm run dev       # look at it
npm test          # its attendance maths
npm run deploy    # build and publish
```

`NEXT_PUBLIC_SITE_URL` sets its address, for search engines. `NEXT_PUBLIC_DOWNLOAD_URL` turns "Coming to Android" into a download button.

</details>

<details>
<summary><b>The admin website</b></summary>
<br>

Lists everyone with a backup: timetable, attendance and history. It can only look, never change anything. [`firestore.rules`](firestore.rules) decides who the admin is, so put your own email there.

1. Add a web app to your Firebase project, and put its keys in `admin.json`, which stays out of the repo:

   ```json
   { "FIREBASE_WEB_API_KEY": "...", "FIREBASE_WEB_APP_ID": "..." }
   ```

2. Publish the rules with `firebase deploy --only firestore:rules`. This replaces the ones that are live.
3. Run `npm run admin:deploy` in `worker/`.
4. Add the address it prints to the authorized domains in Firebase Authentication.

</details>

<details>
<summary><b>Where things are</b></summary>
<br>

```text
lib/
├── main.dart         the app
├── main_share.dart   the website for shared timetables
├── main_admin.dart   the website for the admin
├── config/           constants, routes, feature switches
├── theme/            colours and text styles
├── models/           data classes
├── services/         database, backup, notifications, photos
├── providers/        state
├── utils/            pure logic: attendance maths, dates, dots
├── widgets/          shared widgets
└── screens/          one folder for each screen
worker/               reads timetable photos
test/                 unit, flow and screen tests
```

Data flows one way: screen → provider → service.

</details>

## The dots

There are no videos in Bunk. Each picture is a small greyscale clip, turned into one-colour dots live on the phone with a 4 × 4 Bayer pattern. When the answer changes, the picture breaks into squares and builds the next one. The banner above uses the same trick.

Built with [Flutter](https://flutter.dev), [Provider](https://pub.dev/packages/provider), [sqflite](https://pub.dev/packages/sqflite), [Hanken Grotesk](assets/fonts/HankenGrotesk-OFL.txt) and [DM Mono](assets/fonts/DMMono-OFL.txt).

<p align="center">
  <img src="assets/images/logo.png" width="40" alt=""><br>
  <sub>Yellow, skip. Blue, go.</sub>
</p>
