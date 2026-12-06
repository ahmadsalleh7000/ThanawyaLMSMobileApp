# Tebyan mobile architecture decisions

This foundation establishes app composition, shared infrastructure and one complete local feature. Existing [requirements](MOBILE_REQUIREMENTS.md) and [API integration plan](API_INTEGRATION_PLAN.md) remain the product/backend baseline. The current user request authorizes foundation implementation; decisions about release roles, payments and native links do not block this local phase and are not silently resolved by it.

## Feature boundaries

`features/<feature>/presentation` contains widgets and interaction state. `domain` contains framework-independent values and repository contracts when needed. `data` implements those contracts and owns persistence/transport mapping. `app` composes concrete dependencies, navigation and root app behavior; `core` contains infrastructure shared across features.

Settings has all three layers. Home has presentation only. Domain files import neither Flutter, Riverpod, Dio nor plugin packages. Feature presentation declares injectable repository providers and controllers; bootstrap supplies the data implementation. No feature imports another feature's data layer. Direct constructor injection is used in adapters; Riverpod provides application lifetime, overrides and state subscription.

Avoid generic base classes, a global model directory, a separate service locator, an Either/result library, code generation for providers/models, or a class per trivial getter. Add a use case when real coordination or reusable application intent requires one. Laravel remains responsible for access, grading, deadlines, payments, subscriptions and certificates.

## Dependency decisions

| Dependency                                                                | Decision and purpose                                                                                                                           |
| ------------------------------------------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------- |
| [flutter_riverpod](https://pub.dev/packages/flutter_riverpod)             | One dependency for DI and state. Use providers and AsyncNotifier without code generation; explicit domain contracts support overrides in tests |
| [go_router](https://pub.dev/packages/go_router)                           | Declarative routes, nested navigation, unknown-route recovery and future redirects; provider-owned instance survives preference changes        |
| [dio](https://pub.dev/packages/dio)                                       | Shared interceptors, cancellation/timeouts, future multipart/files; do not wrap every HTTP verb in a redundant client abstraction              |
| [shared_preferences](https://pub.dev/packages/shared_preferences)         | New async API for non-sensitive locale/theme preferences; one versioned serialized record                                                      |
| [flutter_secure_storage](https://pub.dev/packages/flutter_secure_storage) | Platform secure token persistence behind a narrow TokenStore contract; never store access tokens in preferences                                |
| Flutter localizations and intl                                            | Generated ARB resources, localized Flutter controls and directionality; no runtime translation service                                         |
| Flutter test and integration_test                                         | SDK test tools; hand-written fakes avoid another mocking dependency                                                                            |

Dependency resolution selected stable SDK-compatible releases: Riverpod 3.3.2, GoRouter 17.0.0, Dio 5.11.1, shared_preferences 2.5.3, flutter_secure_storage 10.3.4 and intl 0.20.2. The lockfile records exact transitive versions. Newer releases may require a newer SDK; this phase does not upgrade the shared Flutter installation. The installed baseline is Flutter 3.32.7 stable / Dart 3.8.1.

## Configuration and routing

`APP_ENV` and `API_BASE_URL` are compile-time public configuration, with no bundled secrets or default backend origin. Only development supports the offline unconfigured shell. Staging/production require HTTPS; origin validation rejects credentials, queries/fragments and unknown API prefixes. Environment templates are committed with empty URLs; real values remain in ignored files or build-system defines.

This is environment selection, not native Android/iOS flavors. Add flavors only when native IDs, entitlements, signing or distribution actually differ. Generated development package IDs remain provisional.

Routing is one `GoRouter` whose redirect is the pure function `sessionRedirect(session, location)`: restoring/failed → splash, signed out → login/forgot-password, `must_change_password` → new password, payment-only or non-student → restricted, learner → a `StatefulShellRoute` with Home, Courses, Notifications and Account branches (bottom bar below 600dp, navigation rail above). Lessons are pushed on the root navigator so they cover the bar. Unknown routes show localized recovery. Navigation is not universal-link configuration.

## State and persistence

`AsyncNotifier<PreferencesState>` separates initial loading/failure from saving preferences. The UI changes theme/locale only after persistence acknowledges the write. A failed write retains acknowledged state and shows localized feedback. The controller ignores overlapping save attempts while its controls are disabled; it does not imply a background multi-device synchronization queue. Initial failures are explicitly retryable, without automatic retries.

`LocalPreferencesRepository` stores one versioned JSON record using SharedPreferencesAsync. Unknown enum values fall back independently; malformed records fall back to device preferences. Actual platform storage failures propagate so the application can display a recoverable error. Token persistence uses an entirely separate secure adapter and only deletes its own key.

## API boundary

The injected Dio client supplies the configured `/api/` origin, locale and secure token per request. It verifies origin and normalized path before reading the token, disallows automatic redirect following, and does not retry mutations. Authenticated calls and signed media/external payment URLs must not share credential behavior.

`AppFailure` is transport-independent and has a kind, optional HTTP status/machine code, immutable field errors and optional numeric retry delay. Shared presentation translates kinds. There is no response-envelope assumption; feature repositories must parse the actual handler's payload. No backend endpoint is called by the foundation screens.

401 handling: the client records which token each request carried and reports it on a 401; `SessionController.handleUnauthorized` clears storage and state only if that token is still current, so a stale request from an old session never ends a new one. User-scoped providers depend on `sessionUserIdProvider` and are discarded on sign-out or account switch.

## Design and platform boundaries

Colors, spacing, sizing and width limits are centralized. All Dart UI strings are generated from English/Arabic ARB resources. Flutter provides directionality and system-theme behavior. Layouts use safe areas, scrolling and reading-width constraints rather than restricting text scale. Existing theme-specific logos are reused without editing the source assets.

Content screens use skeleton placeholders while loading and keep showing data during pull-to-refresh. Motion is limited to short implicit animations and honors the platform reduce-motion setting (`AppMotion.of`). Lesson content blocks pick their own text direction from their content, so Arabic lessons stay RTL inside the English UI; code, formulas and media controls are always LTR. Font bundling remains later work. Foundation shared widgets provide loading and status/retry presentation without placeholder business data.

Android has Internet permission, backup disabled and API 23 minimum. iOS has version 13 minimum and a runner keychain entitlement. No transport security exception is added globally. A development HTTP URL still needs an appropriate platform-local development policy if used on a device; this phase does not weaken release transport policy. Store IDs/signing, native link association and final launcher artwork remain explicit release tasks.

## Verification approach

Unit tests exercise configuration/security/error mapping, local persistence, secure storage lifecycle, controller save failure and concurrent write suppression. Widget tests exercise navigation, explicit retry, unknown routes, RTL, theme changes and readable phone/tablet layouts at enlarged text. The device integration test exercises real native plugins and state restoration across a fresh app scope without backend calls.

See [phase verification](FOUNDATION_IMPLEMENTATION.md) for actual results and environmental limits. This architecture does not assert that the complete LMS is implemented or production-ready.

## Exams

The server owns timing and grading. The app counts down from the draft's `secondsLeft` on a monotonic stopwatch (`clock.stopwatch()`, so tests use fake time), and re-syncs it on every draft save. That way a wrong phone clock can't add or remove time. Answers autosave 1.5 s after a change, on navigation, and when the app is paused, with at most one save in flight. A failed save shows a banner and is retried. The server grades an expired draft from its last saved answers, which is why saving often matters. Submit is idempotent per `draft_id`, so retrying after a network error can't create a second attempt. Correct answers only come back in a submitted result, and only when the teacher allows review.
