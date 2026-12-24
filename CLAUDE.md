# Bunk

Flutter app that answers one question for college students: "Can I skip this class?"
Android first.

## Storage decisions
- SQLite on the phone is always the source of truth. Every screen reads from it. The cloud is a backup copy.
- Guests get everything except backup and photo reading. Guest data never leaves the phone.
- Photo reading needs Google sign-in, because each read uses a small shared daily allowance.
- Firebase project `bunk-planner-3`, free Spark plan: sign-in and Firestore only. No Cloud Functions, no Firebase Storage.
- A shared timetable travels inside the link, after the `#`. It is never stored online and never has attendance in it. Old links must keep working: a change of the format in `timetable_link.dart` gets a new number.
- The Groq key lives only in the Cloudflare Worker in `worker/`. Never in the app, the repo, a `--dart-define`, Firestore or Remote Config.
- The app must open and work with no internet, no Google Play services and no Firebase answer.
- Never delete or overwrite attendance without a clear yes from the user.

## Read before writing UI
- `uploads/design/DESIGN_SPEC.md`: exact sizes, colours, copy, behaviour and test values. This is the source of truth.
- `uploads/design/screens/*.png`: what each screen must look like (780 x 1688, which is 390 x 844 at 2x). Open the PNG of a screen before you build or change it.
- `uploads/design/reference/dots.js`: the original animation code to port to Dart.
- `uploads/design/reference/app_reference.html`: the original markup, copy and logic for every screen.
- Phase 6: `uploads/design/phase6/PHASE_6_SPEC.md` wins over `DESIGN_SPEC.md` where they differ. Its screens are in `uploads/design/phase6/screens/*.png`, and `uploads/design/phase6/timetable_reference.html` has the drawing code for the grid and the photo scan. Never copy its layout numbers over ones in `theme/`.
- Home screen widgets are on hold. Do not build, plan or prepare them.
- `uploads/` is in `.gitignore`, so searches may skip it. Open these files by their full path.
- NEVER open or search `uploads/*.html` or `uploads/*.pdf`. The HTML export is 25 MB and will fill your context.

## This project is different from most Flutter examples
- Material comes from the `material_ui` package here. Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`. Check `pubspec.yaml` and the installed SDK before using an API you are not sure about.
- People see the name "Bunk". `bunk_planner` stays in the package, the database file and the Firebase project.
- The Android application id and namespace is `com.ascendry.bunkplanner`. It never changes again: Android would treat it as another app.

## Folder structure
```
lib/
├── main.dart        # app entry only, keep it small
├── main_share.dart  # website entry: shows a shared timetable, nothing else
├── config/          # constants, routes, feature switches
├── theme/           # colours, text styles, ThemeData
├── models/          # data classes
├── services/        # database, storage, notifications, home screen widget
├── providers/       # state management
├── utils/           # pure logic: attendance maths, formatters, dot effects maths
├── widgets/         # widgets used by 2 or more screens
└── screens/
    └── <screen_name>/
        ├── <screen_name>_screen.dart
        └── widgets/ # widgets used only by this screen

worker/              # Cloudflare Worker that reads timetable photos (phase 6.5, TypeScript)
```

## Code rules
1. Every screen gets its own folder inside `screens/`.
2. Create a widget in its screen's `widgets/` folder first. Move it to `lib/widgets/` only when a second screen needs it.
3. Before creating a widget, check whether `lib/widgets/` already has one to reuse.
4. Data flows screen → provider → service. No database calls or business logic inside screens or widgets.
5. Use snake_case file names. Screen files end in `_screen.dart`.
6. If a file goes past about 300 lines, split it.
7. Use separate widget classes, not `_buildSomething()` methods. Use `const` wherever possible.
8. Take colours and text styles from `theme/`. Never hardcode them in widgets.
9. Use `ListView.builder` for long lists, keep rebuilds small, dispose every controller and ticker, and wrap continuous animations in `RepaintBoundary`.
10. Do not create new top-level folders in `lib/` or add packages without asking first. Approved for phase 6: `flutter_local_notifications`, `timezone`, `firebase_core`, `firebase_auth`, `cloud_firestore`, `google_sign_in`, `image_picker`, `http`. Approved for sharing: `share_plus`, `qr`. Read each README before using it.

State management: Provider (`ChangeNotifier`). Local database: `sqflite`. Simple settings: `shared_preferences`.

## Design rules that must never break
- Background is pure black. Yellow `#F4C430` means "you can skip". Blue `#3D7BFF` means "go to class". White is for text, buttons and the slide handle.
- Never show the answer by colour alone. There is always a word with it.
- Corners are square. No shadows, gradients, cards or Material ripple effects.
- Two fonts: Hanken Grotesk for reading, DM Mono Medium for labels, buttons and numbers in lists.
- Sentence case. Short, plain, slightly cheeky copy. Use the exact copy in the spec.
- Every tap target is at least 44 px. Every icon-only control has a semantic label.
- When the system asks for reduced motion (`MediaQuery.disableAnimationsOf`), show still pictures and change state instantly.

## Attendance logic rules
- All maths lives in `lib/utils/attendance_calculator.dart` as pure functions with unit tests.
- Use whole numbers. Never compare decimal percentages. Landing exactly on the minimum counts as safe.
- The minimum attendance is a user setting (50 to 95, steps of 5). Never hardcode 75.
- Attended and held totals are always calculated from class records plus the starting numbers. Never store them as totals.

## Commands
- `flutter pub get`
- `dart format lib test`
- `flutter analyze` (must report no issues)
- `flutter test` (must pass)
- `flutter run`
- Website for shared timetables: `flutter build web -t lib/main_share.dart --no-web-resources-cdn`, then `npx wrangler deploy -c site.jsonc` in `worker/`. Deploy only when asked.

A task is done only when analyze and tests pass and you have compared the screen with its PNG.

## How to respond
- When adding a feature, list the files you will create or change before writing code.
- When editing, change only the files that are needed.
- If the design and these rules disagree, or something is missing from the design, stop and ask. Do not invent it.
- Say plainly what you did not finish or could not test.

## Safety
- The repo is public. Never commit `.jks` files, `key.properties`, API keys, `google-services.json`, `firebase_options.dart` or `worker/.dev.vars`.
- Do not commit or push unless asked.
- Never add college portal scraping or ask for portal passwords.
