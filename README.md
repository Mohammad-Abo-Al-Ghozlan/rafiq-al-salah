# Ramadan app

Offline-first Flutter app: prayer times, adhkar, after-salah counter, personal
du'as with reminders, daily Ramadan quiz, and a contact form.

## Extras

- **Today's lantern:** one pane for each prayer, lit when its after-salah adhkar
  are finished. Stored on the phone only.
- Signature footer: © Mo.Ghoz.

## Status

This code was written without access to a Flutter SDK. It has **not been
compiled, analyzed or run yet**. Do the setup below first and fix anything the
analyzer reports before building on top of it.

## Setup

Requires Flutter 3.47 or newer (`flutter upgrade`), because Material now lives
in the `material_ui` package.

```bash
# Generates the missing Gradle, Xcode and icon files. Existing files are kept.
flutter create --org com.ghozdev --project-name ramadan_app --platforms=android,ios .
flutter pub get
dart format .
flutter analyze
flutter test
flutter run
```

Do not add `--overwrite` to `flutter create`: it would replace the manifest,
`Info.plist`, `AppDelegate.swift`, `build.gradle.kts` and `main.dart`.

## Preview in Chrome

```bash
flutter create --org com.ghozdev --project-name ramadan_app --platforms=android,ios,web .
flutter pub get
flutter run -d chrome --dart-define=PREVIEW_NOW=2027-02-12T14:00:00
```

`PREVIEW_NOW` pretends it is Ramadan day 5, so iftar and the quiz are visible.
Leave it out to use the real date. It is ignored in release builds.

The browser is for looking at screens only. Du'as, quiz answers and dhikr counts
are lost on reload, and there are no notifications.

## Configuration

| `--dart-define` | Meaning |
| --- | --- |
| `API_BASE_URL` | Backend origin, HTTPS only (HTTP is accepted for localhost). Without it, content updates and the contact form are off. |

```bash
flutter build appbundle --release --dart-define=API_BASE_URL=https://api.example.com
```

Release signing for Android is read from `android/key.properties`
(`storeFile`, `storePassword`, `keyAlias`, `keyPassword`). It is git-ignored.

## Structure

```text
lib/
  app/        start-up, theme, icons, shared strings, providers, tab shell
  core/       dates, Ramadan calendar, database
  features/   one folder per feature
  services/   notification planner (pure), scheduler, coordinator
  shared/     small reusable widgets
assets/seed/  content shipped in the app
tool/         content check used by CI
```

## Religious content

The files in `assets/seed/` are **starter content and nobody has reviewed them**.
Hadith wording and numbers were matched against the open `hadith-api` dataset,
and Quran text was copied from the `quran-api` dataset. The Ja'fari tasbih still
needs its exact reference. The app marks every such text "بانتظار المراجعة".

After a reviewer approves an item, set its `review`:

```json
"review": { "by": "Reviewer name", "on": "2027-01-05" }
```

`dart run tool/check_content.dart --release` fails until every item is approved.
CI runs it on `v*` tags. Run it yourself before a manual store upload.

## Server contract

- `GET /content/manifest.json`, plus the bundle files it points to
- `POST /api/v1/contact`

The app ignores a downloaded bundle if its hash, version, structure or review is
wrong, and keeps the last good one.

## Before the store release

- [ ] Client confirms the application ID. `com.ghozdev.ramadan_app` is a placeholder and permanent after the first upload.
- [ ] Client confirms the name. "رفيق الصلاة" is a placeholder: `lib/app/config.dart`, `AndroidManifest.xml`, `Info.plist`.
- [ ] App icon and launch screen. `flutter create` adds the Flutter defaults.
- [ ] Times compared with the client's timetable for each city. The default method (Egyptian) is an assumption for Lebanon.
- [ ] Notifications tested on real phones: iPhone, Samsung, Xiaomi, including a restart.
- [ ] Public privacy policy matches the About screen. The server really deletes messages after 12 months.
- [ ] Content approved, and `check_content.dart --release` passes.

## Differences from the system design

| Design | Code | Reason |
| --- | --- | --- |
| adhan package | Own calculator | The package is old. The calculator also handles the Maghrib angle, and is tested against published timetables. |
| drift | sqflite | No code generation for five small tables. |
| go_router | Navigator | Five tabs and a few full-screen pages. |
| One row per content item | One JSON row per bundle | Bundles are always replaced as a whole. |
| phosphor_flutter | Bundled Phosphor font | The package extends `IconData`, which is final now. |

## Known limits

- A phone that never opens the app does not learn a corrected Ramadan date.
- Reminders cover 7 days, or fewer with many du'a reminders, and renew each time the app opens.
- Reminders use the system sound. No adhan audio is included.
- Interface text is Arabic only.
