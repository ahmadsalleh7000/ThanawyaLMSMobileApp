# Tebyan mobile

Flutter student app for the Tebyan LMS (Android and iOS), Arabic-first with full English support.

## What the app does

| Area | Screens | Backend endpoints |
| --- | --- | --- |
| Sign-in | Login (email or phone), forgot password, forced new password, restricted gate | `auth/login`, `auth/me`, `auth/logout`, `auth/forgot-password`, `auth/forced-password` |
| Home | Greeting, streak and stats, 7-day activity chart, continue-learning cards | `me/learning-summary`, `me/learning`, `courses?view=catalog` |
| Courses | Search and filters (all / mine / free), course detail with curriculum by unit, free enrollment | `courses`, `courses/{id}`, `courses/{id}/enroll` |
| Lesson | Video (in-app for direct files, external for YouTube/Vimeo/Drive), structured sections, PDFs, mark complete, prev/next | `…/lessons/{slug}/workspace`, `…/complete`, `media/{id}/access` |
| Exams | Exams tab (course exams + lesson practice), server-saved drafts with resume, countdown from `secondsLeft` with auto-submit, sequential/required-answer rules, results with review when the teacher allows | `me/assessments`, `courses/{id}/assessment[/start\|/draft\|/submit]`, `…/lessons/{slug}/practice/{id}[/start\|/draft]` |
| Assignments | List (Exams tab → Assignments), detail, text and file (PDF/Word/TXT/ZIP ≤ 10 MB) submission, grade and feedback | `me/assignments`, `…/lessons/{slug}/assignments/{id}[/submissions]` |
| Community | Lesson Q&A (ask, reply, edit, delete, report), course discussion, course reviews (moderated) | `…/lessons/{slug}/comments…`, `courses/{id}/discussion…`, `courses/{id}/reviews` |
| Plan | Weekly goal, next lessons, calendar (lessons opening, due dates, live sessions/recordings), weak topics, personal goals | `student/planner`, `student/calendar`, `me/recommendations/weak-topics`, `student/goals` |
| Support | Requests list, new request (category, urgency, screenshot ≤ 5 MB), conversation and reply | `support/tickets…` |
| Notifications | Paged list, unread badge, mark read / mark all read, push notifications (tap opens the feed) | `me/notifications`, `…/read`, `…/read-all`, `me/push-devices` |
| Account | Notification settings (topics, quiet hours, reminder time), profile, read-only subscription status, language/appearance preferences, sign out | `me/subscription`, local preferences |

Deliberately **website-only** (the app says so and links to `WEBSITE_URL` where relevant): registration and subscription payment, data export, parent and teacher accounts. The app is for students only; payment-review and parent/teacher accounts sign in to a gate screen with sign-out.

## Toolchain

Developed with Flutter **3.32.7 stable** and Dart **3.8.1**, the SDK installed in this workspace. This is the tested baseline, not a claim that it is the latest Flutter release. Commit `pubspec.lock` and coordinate SDK/package upgrades as a separate change.

Android minimum API is 24 and iOS minimum version is 15.0 (both required by Firebase Messaging). Native build/signing prerequisites are described below.

Android builds use compile SDK 36, NDK 27.0.12077973, Java 17, AGP 8.9.1 and Gradle 8.12 to match the resolved native plugins.

## Run

From `mobile/`:

```sh
flutter pub get
flutter gen-l10n
flutter run
```

The development shell runs without an API URL so the foundation can be reviewed without inventing a backend origin. Backend services deliberately fail configuration validation if accessed before an origin is supplied.

Without an explicit `APP_ENV`, debug/profile runs select development and release runs select production. A release launch therefore requires a valid API configuration rather than silently running with a development default.

For a configured environment:

```sh
cp config/development.example.json config/development.json
# Edit API_BASE_URL to the actual backend URL, including its /api prefix.
flutter run --dart-define-from-file=config/development.json
```

Example files use the reserved `tibyan.example` domain, which never resolves, until the real domain is bought: replace `API_BASE_URL` and `WEBSITE_URL` then. `WEBSITE_URL` is optional; without it the app names the website but shows no link.

Use the staging/production example files similarly. Only development accepts an empty origin or HTTP; staging and production require an explicit HTTPS URL ending in `/api`. Environment names are exactly `development`, `staging`, and `production`. Relative URLs, URL credentials, fragments and queries are rejected. Local configuration files are ignored by Git; example files contain no fabricated origin.

Dart defines are compiled into the app and are **not a secret store**. Do not put payment keys, backend secrets or access tokens in configuration. This phase uses compile-time environment selection rather than introducing native product flavors before signing/distribution requirements are known.

## Push notifications

Every in-app notification the backend creates is also pushed to the student's signed-in phones through Firebase Cloud Messaging (FCM HTTP v1).

- **Backend:** set `FCM_CREDENTIALS` to the path of a Firebase service-account JSON file (kept outside Git). Unset = push is off and nothing is queued. Delivery runs on the queue worker (`SendPushNotification`, 3 tries with backoff). Quiet hours from notification preferences suppress the alert only; the item stays in the feed. Tokens Firebase reports as unregistered are deleted.
- **App open:** Android and iOS show no system banner for a push that arrives while the app is in front, so the app shows its own (title and body, with an "Open" button to the feed) and refreshes the feed.
- **Security:** a device registration is tied to the Sanctum token that created it, so logout, "sign out other devices" and deactivation remove it in the database. On sign-out the app also deletes its FCM token locally. Only accounts that pass the learner gate register.
- **App:** fill the `FIREBASE_*` keys in `config/<env>.json` from the Firebase console (Project settings → Your apps). These are public client identifiers, not secrets; no `google-services.json` or `GoogleService-Info.plist` is needed. Empty keys = push is off. Permission is requested after sign-in; a denied permission means no registration.
- **Android:** notifications use the `tibyan_general` channel (created in `MainActivity`, localized name) and the white `ic_notification` status-bar icon.
- **iOS (needs a Mac):** in the Apple Developer account enable Push Notifications for `com.tibyan.app`, create an APNs auth key and upload it in Firebase → Cloud Messaging. The runner already has the `aps-environment` entitlement and the `remote-notification` background mode; run `pod install` after the iOS 15 target change.

## Project layout

```text
lib/
  app/                         Bootstrap, dependency composition, router, app widget
  core/
    config/                    Validated public environment configuration
    errors/                    Transport-independent failure model
    l10n/arb/                  English and Arabic translations
    l10n/generated/            Generated localization classes, ignored by Git
    network/                   Dio creation, security boundary and failure mapping
    storage/                   Token contract and OS secure-storage adapter
    theme/                     Semantic light/dark themes and shared tokens
    widgets/                   Responsive content, brand, loading/status widgets
  features/
    home/presentation/         Welcome screen
    settings/
      domain/                  Pure Dart preferences and repository contract
      data/                    SharedPreferencesAsync persistence
      presentation/            AsyncNotifier state and settings screen
test/                          Unit and widget tests with injected fakes
integration_test/              Native persistence and navigation smoke journey
config/                        Public environment templates
docs/                          Discovery documents and architecture decisions
```

Features: `auth`, `catalog`, `learning`, `notifications`, `settings` (data/domain/presentation) and `home` (presentation only, composes the others). Create layers only where there is behavior to separate. Avoid empty feature folders, generic base repositories and use-case wrappers that only rename a single repository call.

## State and dependency injection

Riverpod is the single state and dependency-injection approach. The composition root supplies configuration and the settings repository through `ProviderScope` overrides. Controllers consume domain repository contracts; concrete storage is constructed only in composition. HTTP and secure storage providers are lazy and dispose owned resources.

Settings exposes `AsyncValue<PreferencesState>`: initial loading/error, acknowledged preferences, saving and failed-save feedback. A failed save preserves the previous preferences; controls are disabled during a write to avoid races. Explicit retry handles initial storage errors. Locale/theme changes preserve the router instance and navigation history.

Tests override contracts with fakes. Future backend features should inject the shared Dio client into their data repositories and map endpoint-specific DTOs there. No universal API-response unwrapping or Laravel business rules are implemented in mobile.

## Localization and theme

All Dart UI copy comes from `app_en.arb` and `app_ar.arb`. Run `flutter gen-l10n` after changing them; do not edit generated classes. Flutter localization delegates provide RTL/LTR layout, localized platform controls and device-language fallback. Appearance offers light/dark/system and follows device brightness in system mode.

The theme centralizes color, spacing, control sizing and layout limits using the existing LMS palette and copied brand marks. The app bundles Cairo, the website's font, in four static weights (400/600/700/800) cut from Google Fonts' variable Cairo. Flutter picks the file by `fontWeight`, which a variable font would ignore. Its OFL license ships as an asset and shows on the Licenses page. Phone/tablet layouts scroll and constrain reading width without limiting system text scale.

## Networking and security boundaries

- Use API-relative endpoint paths such as `courses` with the configured `/api/` base. Only verified existing endpoints may be added in feature phases.
- Requests receive `Accept: application/json`, the currently selected `Accept-Language`, and the latest token from OS secure storage when present.
- The client rejects other origins and paths outside the API prefix before reading credentials. Automatic redirects and automatic retries are disabled. Use a separate unauthenticated client for external providers and signed media URLs in future phases.
- Dio failures carry an `AppFailure` in `DioException.error`, with status, safe kind, optional machine code, field errors and numeric `Retry-After`. Presentation maps kinds to localized copy. Repositories should translate transport exceptions at their domain boundary.
- No logging interceptor records credentials, body contents or signed URLs. Tokens do not use shared preferences. Android backups are disabled; iOS storage is restricted to the unlocked current device and has a configured keychain entitlement.
- `SessionController` owns sign-in state; `sessionRedirect` in `app/router/app_router.dart` derives every gate (splash → login → forced password → restricted → app) from it.
- A 401 reports the token *that request carried*; the session ends only if that is still the stored token, so a late response from an old session cannot sign out a new one.
- Restoring a session on a network error shows retry; only a 401 clears the token. Logout always clears the local token, even offline.
- User-scoped providers watch `sessionUserIdProvider`, so sign-out or account switch drops all cached user data.
- Server `message` text is kept only for 4xx business denials (prerequisites, completion rules); 5xx text is discarded.
- Release Android builds forbid cleartext HTTP; only the debug manifest allows it for a local dev API.
- Providers never auto-retry (`ProviderScope(retry: null)`); every failure view has an explicit retry.

## Checks

```sh
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
flutter test integration_test/foundation_test.dart -d <device-id>
```

`test/features/contract_test.dart` parses real backend responses captured in `test/fixtures/` (tokens replaced). `test/app/app_test.dart` drives full journeys with in-memory repository fakes, lays out every main screen in Arabic at 2× text on 320/390/1024-wide screens, and runs Android tap-target, label and contrast guidelines. Unit/widget tests also verify environment validation, HTTP authorization boundaries and failure handling, secure-token lifecycle with a platform fake, preference persistence/failure/race handling, navigation, Arabic RTL, light/dark/system and large text at phone/tablet sizes. The integration test uses actual preference and secure-storage plugins, rebuilds the app scope to verify persistence, and restores pre-test preferences/token in `finally`.

## Platform and release work remaining

- App ID is `com.tibyan.app` on Android and iOS. It cannot change after the first store upload, so confirm it before then.
- Launcher icons (Android legacy, adaptive with monochrome, iOS) are generated from the website logo `tibyan-icon-blue-light.png`. Store metadata (screenshots, descriptions, privacy form) remains release work.
- Android release signing: copy `android/key.properties.example` to `android/key.properties` (gitignored), create the upload key with the `keytool` command in that file, and fill in the passwords. Keep the keystore and passwords outside Git and back them up: a lost upload key needs a Play support reset. Without `key.properties`, release builds stay **unsigned**; they never fall back to the debug key. Verified with a throwaway key: `flutter build apk --release --split-per-abi` produces signed APKs of 22–25 MB per ABI.
- iOS requires macOS/Xcode/CocoaPods, a development team and device/simulator validation. The Podfile targets iOS 15 and the runner includes the secure-storage entitlement. Linux checks cannot establish iOS build/signing success.
- Real API/website domains, the Firebase project and native domain association are still to be configured.
- Crash reporting: uncaught Flutter and platform errors go to `POST /api/client-errors`, which stores them as `mobile_error` incidents next to the server's own. Reports are deduplicated, capped at 10 per session, sent only when signed in, and never from development builds. Set `APP_VERSION` in the config file so incidents name the build. Firebase Crashlytics was not used: it needs its Gradle plugin and a real Firebase project before it can run safely.

### Release checklist

1. Set `APP_VERSION` and `version:` in `pubspec.yaml` to the same value.
2. Configure release signing (see above), then `flutter build appbundle --release --dart-define-from-file=config/production.json`.
3. Run `flutter analyze`, `flutter test`, and the backend `composer test` (the app depends on its contracts).
4. Smoke test on a real device in Arabic and English: sign in, open a lesson, take a practice quiz, submit an assignment, receive a push.

See [architecture decisions](docs/ARCHITECTURE.md), [phase verification](docs/FOUNDATION_IMPLEMENTATION.md), and the [discovery index](docs/README.md).
