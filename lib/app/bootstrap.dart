import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/config/app_config.dart';
import '../core/errors/error_reporter.dart';
import '../features/assessments/data/api_assessment_repository.dart';
import '../features/assignments/data/api_assignment_repository.dart';
import '../features/community/data/api_community_repository.dart';
import '../features/planning/data/api_planning_repository.dart';
import '../features/planning/presentation/plan_screen.dart';
import '../features/support/data/api_support_repository.dart';
import '../features/support/presentation/support_screens.dart';
import '../features/community/presentation/community_providers.dart';
import '../features/assignments/presentation/assignments.dart';
import '../features/assessments/presentation/assessment_providers.dart';
import '../features/auth/data/api_auth_repository.dart';
import '../features/auth/presentation/session_controller.dart';
import '../features/catalog/data/api_catalog_repository.dart';
import '../features/catalog/presentation/catalog_providers.dart';
import '../features/certificates/data/api_certificate_repository.dart';
import '../features/certificates/presentation/certificates.dart';
import '../features/learning/data/api_learning_repository.dart';
import '../features/learning/presentation/learning_providers.dart';
import '../features/notifications/data/api_notification_repository.dart';
import '../features/notifications/presentation/notifications_controller.dart';
import '../features/push/data/api_push_repository.dart';
import '../features/push/data/firebase_push_messaging.dart';
import '../features/push/presentation/push_sync.dart';
import '../features/settings/data/local_preferences_repository.dart';
import '../features/subscription/data/api_subscription_repository.dart';
import '../features/subscription/presentation/subscription_providers.dart';
import '../features/settings/presentation/preferences_controller.dart';
import 'dependencies.dart';
import 'tebyan_app.dart';

void bootstrap() {
  WidgetsFlutterBinding.ensureInitialized();
  // The OFL requires shipping the font's license; it shows in Licenses.
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks([
      'Cairo',
    ], await rootBundle.loadString('assets/fonts/Cairo-OFL.txt'));
  });
  final config = AppConfig.fromEnvironment();
  final firebase = firebaseOptionsFromEnvironment();
  final container = ProviderContainer(
    // No silent automatic retries: 401/403/422 must not be replayed, and
    // every screen offers an explicit retry for transient failures.
    retry: (_, _) => null,
    overrides: [
      appConfigProvider.overrideWithValue(config),
      preferencesRepositoryProvider.overrideWithValue(
        LocalPreferencesRepository(SharedPreferencesAsync()),
      ),
      authRepositoryProvider.overrideWith(
        (ref) => ApiAuthRepository(
          ref.watch(apiClientProvider),
          ref.watch(tokenStoreProvider),
        ),
      ),
      catalogRepositoryProvider.overrideWith(
        (ref) => ApiCatalogRepository(ref.watch(apiClientProvider)),
      ),
      learningRepositoryProvider.overrideWith(
        (ref) => ApiLearningRepository(ref.watch(apiClientProvider)),
      ),
      notificationRepositoryProvider.overrideWith(
        (ref) => ApiNotificationRepository(ref.watch(apiClientProvider)),
      ),
      assessmentRepositoryProvider.overrideWith(
        (ref) => ApiAssessmentRepository(ref.watch(apiClientProvider)),
      ),
      assignmentRepositoryProvider.overrideWith(
        (ref) => ApiAssignmentRepository(ref.watch(apiClientProvider)),
      ),
      communityRepositoryProvider.overrideWith(
        (ref) => ApiCommunityRepository(ref.watch(apiClientProvider)),
      ),
      planningRepositoryProvider.overrideWith(
        (ref) => ApiPlanningRepository(ref.watch(apiClientProvider)),
      ),
      supportRepositoryProvider.overrideWith(
        (ref) => ApiSupportRepository(ref.watch(apiClientProvider)),
      ),
      notificationSettingsRepositoryProvider.overrideWith(
        (ref) => ApiSupportRepository(ref.watch(apiClientProvider)),
      ),
      certificateRepositoryProvider.overrideWith(
        (ref) => ApiCertificateRepository(ref.watch(apiClientProvider)),
      ),
      subscriptionRepositoryProvider.overrideWith(
        (ref) => ApiSubscriptionRepository(ref.watch(apiClientProvider)),
      ),
      pushRepositoryProvider.overrideWith(
        (ref) => ApiPushRepository(ref.watch(apiClientProvider)),
      ),
      if (firebase != null)
        pushMessagingProvider.overrideWithValue(
          FirebasePushMessaging(firebase),
        ),
    ],
  );
  ErrorReporter(
    enabled: () =>
        config.environment != AppEnvironment.development &&
        container.read(sessionUserIdProvider) != null,
    send: (report) => container
        .read(apiClientProvider)
        .post<Object?>('client-errors', data: report),
  ).install();
  runApp(
    UncontrolledProviderScope(container: container, child: const TebyanApp()),
  );
}
