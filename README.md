# Tebyan mobile

Flutter application foundation for the existing Tebyan LMS, with Android and iOS runners. The current app contains a localized welcome screen and persistent language/appearance preferences. Authentication, learning, commerce and other LMS journeys remain in later phases; opening the app makes no backend calls.

## Toolchain

Developed with Flutter **3.32.7 stable** and Dart **3.8.1**, the SDK installed in this workspace. This is the tested baseline, not a claim that it is the latest Flutter release. Commit `pubspec.lock` and coordinate SDK/package upgrades as a separate change.

Android minimum API is 23 and iOS minimum version is 13.0. Native build/signing prerequisites are described below.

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

Use the staging/production example files similarly. Only development accepts an empty origin or HTTP; staging and production require an explicit HTTPS URL ending in `/api`. Environment names are exactly `development`, `staging`, and `production`. Relative URLs, URL credentials, fragments and queries are rejected. Local configuration files are ignored by Git; example files contain no fabricated origin.

Dart defines are compiled into the app and are **not a secret store**. Do not put payment keys, backend secrets or access tokens in configuration. This phase uses compile-time environment selection rather than introducing native product flavors before signing/distribution requirements are known.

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

Create data/domain/presentation layers only where there is behavior to separate. The welcome screen needs presentation only. Settings demonstrates the complete feature boundary. Avoid empty feature folders, generic base repositories and use-case wrappers that only rename a single repository call.

## State and dependency injection

Riverpod is the single state and dependency-injection approach. The composition root supplies configuration and the settings repository through `ProviderScope` overrides. Controllers consume domain repository contracts; concrete storage is constructed only in composition. HTTP and secure storage providers are lazy and dispose owned resources.

Settings exposes `AsyncValue<PreferencesState>`: initial loading/error, acknowledged preferences, saving and failed-save feedback. A failed save preserves the previous preferences; controls are disabled during a write to avoid races. Explicit retry handles initial storage errors. Locale/theme changes preserve the router instance and navigation history.

Tests override contracts with fakes. Future backend features should inject the shared Dio client into their data repositories and map endpoint-specific DTOs there. No universal API-response unwrapping or Laravel business rules are implemented in mobile.

## Localization and theme

All Dart UI copy comes from `app_en.arb` and `app_ar.arb`. Run `flutter gen-l10n` after changing them; do not edit generated classes. Flutter localization delegates provide RTL/LTR layout, localized platform controls and device-language fallback. Appearance offers light/dark/system and follows device brightness in system mode.

The theme centralizes color, spacing, control sizing and layout limits using the existing LMS palette and copied brand marks. Platform fonts are used for this foundation; bundling approved Cairo/Inter files and final typography remains a design/content phase. Phone/tablet layouts scroll and constrain reading width without limiting system text scale.

## Networking and security boundaries

- Use API-relative endpoint paths such as `courses` with the configured `/api/` base. Only verified existing endpoints may be added in feature phases.
- Requests receive `Accept: application/json`, the currently selected `Accept-Language`, and the latest token from OS secure storage when present.
- The client rejects other origins and paths outside the API prefix before reading credentials. Automatic redirects and automatic retries are disabled. Use a separate unauthenticated client for external providers and signed media URLs in future phases.
- Dio failures carry an `AppFailure` in `DioException.error`, with status, safe kind, optional machine code, field errors and numeric `Retry-After`. Presentation maps kinds to localized copy. Repositories should translate transport exceptions at their domain boundary.
- No logging interceptor records credentials, body contents or signed URLs. Tokens do not use shared preferences. Android backups are disabled; iOS storage is restricted to the unlocked current device and has a configured keychain entitlement.
- Actual login/logout, token revocation handling, user-scoped cache cleanup and role/password/payment-only guards belong to the authentication phase. A 401 is classified now; no authenticated session behavior is fabricated.

## Checks

```sh
flutter pub get
flutter gen-l10n
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
flutter test integration_test/foundation_test.dart -d <device-id>
```

Unit/widget tests verify environment validation, HTTP authorization boundaries and failure handling, secure-token lifecycle with a platform fake, preference persistence/failure/race handling, navigation, Arabic RTL, light/dark/system and large text at phone/tablet sizes. The integration test uses actual preference and secure-storage plugins, rebuilds the app scope to verify persistence, and restores pre-test preferences/token in `finally`.

## Platform and release work remaining

- Android app ID `com.example.tebyan_mobile` and iOS bundle ID `com.example.tebyanMobile` are development identifiers, not an asserted owned production namespace. Confirm final identifiers before store registration or associated-domain setup.
- Launcher icons/splash are generated Flutter placeholders; approved branding is reused inside the app. Final launcher assets, app name spelling, signing and store metadata remain release decisions.
- Android release signing intentionally does not fall back to the debug key. Supply a dedicated release signing configuration in a future release phase; keep signing material outside Git.
- iOS requires macOS/Xcode/CocoaPods, a development team and device/simulator validation. The Podfile targets iOS 13 and the runner includes the secure-storage entitlement. Linux checks cannot establish iOS build/signing success.
- Backend URLs, native domain association, real sessions and production API integrations remain unconfigured in this foundation.

See [architecture decisions](docs/ARCHITECTURE.md), [phase verification](docs/FOUNDATION_IMPLEMENTATION.md), and the [discovery index](docs/README.md).
