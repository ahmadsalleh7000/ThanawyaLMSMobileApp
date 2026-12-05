# Flutter foundation implementation

Implemented on 29 November 2026 in response to the request to initialize Flutter and establish a scalable, simple feature-first architecture. This phase initializes and verifies the mobile foundation; it does not implement LMS authentication, course features, payments or backend changes.

## Delivered

- Android and iOS Flutter runners, reproducible dependency lockfile and strict analyzer configuration.
- `app` composition/bootstrap/router, shared `core` infrastructure and feature-local layer boundaries.
- Riverpod dependency injection and AsyncNotifier state; settings provides a complete presentation/domain/data example with a framework-independent repository contract.
- Validated development/staging/production Dart defines with no default API origin; secure configuration rules and ignored local files.
- GoRouter welcome/preferences navigation, preserved history during theme/locale changes, and localized unknown-route recovery.
- Dio timeouts, origin/path restriction, current secure-token and locale headers, no automatic redirect/retry, and typed central failure mapping without a universal payload wrapper.
- OS secure token storage, separate from non-sensitive preference storage; native keychain configuration and disabled Android backups.
- English/Arabic generated localization, RTL/LTR, light/dark/system themes, centralized styling and adaptive reading-width layouts.
- Reused existing theme-specific brand marks, shared loading/status/retry widgets and a simple working welcome/preferences UI.
- Unit, widget and native integration tests; run and contribution guidance in the [mobile README](../README.md).

## Verification

Toolchain: Flutter 3.32.7 stable, Dart 3.8.1, Java 17; Android emulator running Android 15 / API 35. The SDK is the installed workspace baseline, not asserted to be the latest stable release.

| Check                                                                    | Result                                                                                                                                      |
| ------------------------------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `flutter pub get` and `flutter gen-l10n`                                 | Passed; dependencies resolved and both locales generated                                                                                    |
| Dart formatter                                                           | Passed for application, unit/widget test and integration test sources                                                                       |
| `flutter analyze`                                                        | Passed with no issues                                                                                                                       |
| `flutter test --coverage --reporter expanded`                            | Passed: 20 unit/widget tests                                                                                                                |
| `flutter test integration_test/foundation_test.dart -d emulator-5554`    | Passed: native persistence/navigation/localization journey, including secure-storage read/write/delete and restored prior test-device state |
| Android debug APK build                                                  | Passed as part of the emulator integration test; SDK/NDK compatibility alignment is being verified separately below                         |
| ARB key parity, domain dependency boundary, iOS plist/entitlement syntax | Passed local consistency checks                                                                                                             |
| iOS native build/device test                                             | Not run: macOS/Xcode is unavailable on this Linux host                                                                                      |
| Backend integration and production payment/session tests                 | Not run: no backend feature or real origin is configured in this phase                                                                      |

The native integration journey verifies persistence across a fresh app scope, not an operating-system process-kill recovery or a real authenticated session. The widget accessibility check covers Android tap-target size, labels and text contrast for the current welcome/preferences controls; it does not establish full application accessibility compliance. Large-text Arabic layouts were tested at phone and tablet sizes.

The resolved native plugins require compile SDK 36 and NDK 27.0.12077973. These are explicitly configured, with Android Gradle plugin 8.9.1 and the generated Gradle 8.12 wrapper. API 36 requires at least AGP 8.9.1 according to the [Android compatibility table](https://developer.android.com/build/releases/about-agp). Minimum device API remains 23; compile SDK is not the minimum supported device version.

## Remaining decisions and platform work

1. Replace development package/bundle identifiers and generated launcher/splash artwork before distribution. The UI currently reuses the website's localized TIBYAN/تِبيان branding; final spelling and owned identifiers remain release decisions.
2. Supply actual environment API origins before implementing network-backed features. Staging/production templates intentionally fail validation until populated.
3. Implement real authentication with account gates and coordinated revocation/navigation in its requested phase. Token storage and 401 classification alone are not authentication.
4. Confirm release roles, payment approach and native-link strategy when their features are requested; those choices did not need to block local foundation work.
5. Verify iOS secure storage, signing and native behavior on macOS. Android release signing requires a dedicated key; the generated debug-key fallback was removed.
6. Bundle approved fonts and finish detailed screen design during the UI phase. This foundation uses native system fonts with readable line spacing and supports text scaling.
7. Coordinate a future Flutter/package baseline upgrade if desired; this phase did not modify the shared SDK or silently adopt incompatible package versions.

See [architecture decisions](ARCHITECTURE.md) for dependency rationale, feature boundaries and extension guidance. All implementation changes are confined to `mobile/`; the existing Laravel and React application code is unchanged.
