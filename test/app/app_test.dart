import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/app/dependencies.dart';
import 'package:tebyan_mobile/app/router/app_router.dart';
import 'package:tebyan_mobile/app/tebyan_app.dart';
import 'package:tebyan_mobile/core/config/app_config.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/features/assessments/domain/assessment.dart';
import 'package:tebyan_mobile/features/assessments/presentation/assessment_providers.dart';
import 'package:tebyan_mobile/features/assessments/presentation/exam_screen.dart';
import 'package:tebyan_mobile/features/assignments/presentation/assignments.dart';
import 'package:tebyan_mobile/features/auth/domain/app_user.dart';
import 'package:tebyan_mobile/features/push/domain/push.dart';
import 'package:tebyan_mobile/features/community/domain/community.dart';
import 'package:tebyan_mobile/features/community/presentation/community_providers.dart';
import 'package:tebyan_mobile/features/planning/presentation/plan_screen.dart';
import 'package:tebyan_mobile/features/support/presentation/support_screens.dart';
import 'package:tebyan_mobile/features/auth/presentation/account_screen.dart';
import 'package:tebyan_mobile/features/auth/presentation/session_controller.dart';
import 'package:tebyan_mobile/features/catalog/presentation/catalog_providers.dart';
import 'package:tebyan_mobile/features/catalog/presentation/learning_paths.dart';
import 'package:tebyan_mobile/features/certificates/presentation/certificates.dart';
import 'package:tebyan_mobile/features/learning/domain/learning.dart';
import 'package:tebyan_mobile/features/learning/presentation/learning_providers.dart';
import 'package:tebyan_mobile/features/notifications/presentation/notifications_controller.dart';
import 'package:tebyan_mobile/features/notifications/presentation/notifications_screen.dart';
import 'package:tebyan_mobile/features/push/presentation/push_sync.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/presentation/preferences_controller.dart';
import 'package:tebyan_mobile/features/subscription/domain/subscription.dart';
import 'package:tebyan_mobile/features/subscription/presentation/subscription_providers.dart';
import '../support/fakes.dart';

class Harness {
  Harness({AppUser? user = student, AppPreferences? preferences})
    : auth = FakeAuthRepository(restored: user),
      prefs = MemoryPreferencesRepository()
        ..value = preferences ?? const AppPreferences();
  final FakeAuthRepository auth;
  final MemoryPreferencesRepository prefs;
  final catalog = FakeCatalogRepository();
  final learning = FakeLearningRepository();
  final notifications = FakeNotificationRepository();
  final subscription = FakeSubscriptionRepository();
  final certificates = FakeCertificateRepository();
  final assessments = FakeAssessmentRepository();
  final assignments = FakeAssignmentRepository();
  final community = FakeCommunityRepository();
  final planning = FakePlanningRepository();
  final support = FakeSupportRepository();
  final push = FakePushMessaging();
  final pushServer = FakePushRepository();

  // A fresh key so a second harness in one test gets a fresh container.
  Widget build() => ProviderScope(
    key: UniqueKey(),
    retry: (_, _) => null,
    overrides: [
      preferencesRepositoryProvider.overrideWithValue(prefs),
      authRepositoryProvider.overrideWithValue(auth),
      catalogRepositoryProvider.overrideWithValue(catalog),
      learningRepositoryProvider.overrideWithValue(learning),
      notificationRepositoryProvider.overrideWithValue(notifications),
      subscriptionRepositoryProvider.overrideWithValue(subscription),
      certificateRepositoryProvider.overrideWithValue(certificates),
      assessmentRepositoryProvider.overrideWithValue(assessments),
      assignmentRepositoryProvider.overrideWithValue(assignments),
      communityRepositoryProvider.overrideWithValue(community),
      planningRepositoryProvider.overrideWithValue(planning),
      supportRepositoryProvider.overrideWithValue(support),
      notificationSettingsRepositoryProvider.overrideWithValue(support),
      pushMessagingProvider.overrideWithValue(push),
      pushRepositoryProvider.overrideWithValue(pushServer),
      appConfigProvider.overrideWithValue(
        AppConfig.parse(
          environment: 'development',
          apiBaseUrl: '',
          websiteUrl: 'https://tibyan.example',
        ),
      ),
    ],
    child: const TebyanApp(),
  );

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(build());
    await tester.pumpAndSettle();
  }
}

void go(WidgetTester tester, String path) => ProviderScope.containerOf(
  tester.element(find.byType(TebyanApp)),
).read(appRouterProvider).go(path);

void main() {
  testWidgets('signs in, resumes a course, completes a lesson', (tester) async {
    final harness = Harness(user: null);
    await harness.pump(tester);

    expect(find.text('Welcome back'), findsOneWidget);
    await tester.enterText(
      find.byType(TextFormField).at(0),
      'mona@example.com',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();

    expect(find.textContaining('Mona'), findsOneWidget);
    expect(find.text('3-day streak'), findsOneWidget);
    expect(find.text('Python from the Beginning'), findsOneWidget);
    expect(find.text('Up next: Introduction'), findsOneWidget);

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();
    expect(find.text('Introduction'), findsOneWidget);
    expect(harness.learning.progress, contains('intro:opened'));
    expect(find.text('print("hi")'), findsOneWidget);

    await tester.tap(find.text('I watched it'));
    await tester.pumpAndSettle();
    expect(harness.learning.progress, contains('intro:video'));

    await tester.tap(find.text('Mark as complete'));
    await tester.pumpAndSettle();
    expect(harness.learning.completed, ['intro']);
    expect(find.text('Milestone unlocked! Lesson completed.'), findsOneWidget);
    expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
  });

  testWidgets('shows the server credential message on the identity field', (
    tester,
  ) async {
    final harness = Harness(user: null);
    harness.auth.loginError = AppFailure(
      kind: FailureKind.validation,
      fieldErrors: {
        'identity': ['The provided credentials are incorrect.'],
      },
    );
    await harness.pump(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'x@example.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'wrong');
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(
      find.text('The provided credentials are incorrect.'),
      findsOneWidget,
    );
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('validates empty login fields locally', (tester) async {
    await Harness(user: null).pump(tester);
    await tester.tap(find.text('Sign in'));
    await tester.pumpAndSettle();
    expect(find.text('This field is required.'), findsNWidgets(2));
  });

  testWidgets('temporary-password accounts must set a new password first', (
    tester,
  ) async {
    await Harness(
      user: const AppUser(
        id: 2,
        name: 'Temp',
        email: 't@example.com',
        role: UserRole.student,
        mustChangePassword: true,
      ),
    ).pump(tester);
    expect(find.text('Create a new password'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'short');
    await tester.enterText(find.byType(TextFormField).at(1), 'short');
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
    expect(find.text('Use at least 8 characters.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'long-enough');
    await tester.enterText(find.byType(TextFormField).at(1), 'long-enough');
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
    expect(find.text('Continue learning'), findsOneWidget);
  });

  testWidgets('payment-review and non-student accounts are held at a gate', (
    tester,
  ) async {
    await Harness(
      user: const AppUser(
        id: 3,
        name: 'P',
        email: 'p@example.com',
        role: UserRole.student,
        paymentOnly: true,
      ),
    ).pump(tester);
    expect(find.text('Your registration is under review'), findsOneWidget);

    final parent = Harness(
      user: const AppUser(
        id: 4,
        name: 'G',
        email: 'g@example.com',
        role: UserRole.parent,
      ),
    );
    await parent.pump(tester);
    expect(find.text('Use the website for this account'), findsOneWidget);
    await tester.tap(find.text('Sign out'));
    await tester.pumpAndSettle();
    expect(parent.auth.logouts, 1);
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('a 401 for the current token signs out; a stale one does not', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(TebyanApp)),
    );
    final session = container.read(sessionControllerProvider.notifier);

    await session.handleUnauthorized('old-token');
    await tester.pumpAndSettle();
    expect(find.text('Continue learning'), findsOneWidget);

    await session.handleUnauthorized('token-1');
    await tester.pumpAndSettle();
    expect(find.text('Welcome back'), findsOneWidget);
  });

  testWidgets('push: registers learners, opens the feed, drops on sign-out', (
    tester,
  ) async {
    final harness = Harness(
      preferences: const AppPreferences(language: AppLanguage.arabic),
    );
    await harness.pump(tester);
    expect(harness.pushServer.registrations, ['fcm-1:android:ar']);

    harness.push.refreshes.add('fcm-2');
    await tester.pumpAndSettle();
    expect(harness.pushServer.registrations.last, 'fcm-2:android:ar');

    final before = harness.notifications.loads;
    harness.push.opened.add(null);
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(harness.notifications.loads, greaterThan(before));

    await ProviderScope.containerOf(
      tester.element(find.byType(TebyanApp)),
    ).read(sessionControllerProvider.notifier).logout();
    await tester.pumpAndSettle();
    expect(harness.push.disables, 1);
  });

  testWidgets('push in the foreground shows a banner that opens the feed', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    harness.push.foreground.add(
      const PushMessage(
        title: 'New grade',
        body: 'Your assignment was graded.',
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('New grade\nYour assignment was graded.'), findsOneWidget);
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
  });

  testWidgets('push: accounts held at a gate never register', (tester) async {
    final harness = Harness(
      user: const AppUser(
        id: 3,
        name: 'P',
        email: 'p@example.com',
        role: UserRole.student,
        paymentOnly: true,
      ),
    );
    await harness.pump(tester);
    expect(harness.pushServer.registrations, isEmpty);
  });

  testWidgets('subscription status is read-only and links to the website', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.account);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Subscription'));
    await tester.pumpAndSettle();
    expect(find.text('Your subscription is active'), findsOneWidget);
    expect(find.text('Semester plan'), findsOneWidget);
    expect(find.text('30 days left'), findsOneWidget);
    expect(find.text('Manage on the website'), findsOneWidget);

    harness.subscription.value = const SubscriptionStatus(
      state: SubscriptionState.rejected,
      pending: PendingPayment(
        amount: 450,
        currency: 'EGP',
        reviewNote: 'الإيصال غير واضح',
      ),
    );
    ProviderScope.containerOf(
      tester.element(find.byType(TebyanApp)),
    ).invalidate(subscriptionProvider);
    await tester.pumpAndSettle();
    expect(find.text('We need more information'), findsOneWidget);
    expect(find.text('الإيصال غير واضح'), findsOneWidget);
  });

  testWidgets('profile edit updates the session; unverified email resends', (
    tester,
  ) async {
    final harness = Harness(
      user: const AppUser(
        id: 1,
        name: 'Mona Adel',
        email: 'mona@example.com',
        role: UserRole.student,
        emailVerified: false,
      ),
    );
    await harness.pump(tester);
    go(tester, AppPaths.account);
    await tester.pumpAndSettle();
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resend link'));
    await tester.pumpAndSettle();
    expect(harness.auth.calls, ['verify']);

    await tester.enterText(find.byType(TextFormField).first, 'M');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(find.text('Enter at least 2 characters.'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).first, 'Mona Samir');
    await tester.tap(find.text('Save changes'));
    await tester.pumpAndSettle();
    expect(harness.auth.calls.last, 'profile:Mona Samir:mona@example.com');
    expect(find.text('Profile saved.'), findsOneWidget);
  });

  testWidgets('change password shows server field errors, then succeeds', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.account);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'wrong');
    await tester.enterText(fields.at(1), 'newsecret1');
    await tester.enterText(fields.at(2), 'newsecret1');
    harness.auth.accountError = AppFailure(
      kind: FailureKind.validation,
      fieldErrors: const {
        'current_password': ['The password is incorrect.'],
      },
    );
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
    expect(find.text('The password is incorrect.'), findsOneWidget);

    harness.auth.accountError = null;
    await tester.tap(find.text('Save password'));
    await tester.pumpAndSettle();
    expect(harness.auth.calls.last, 'password:wrong:newsecret1');
    expect(find.byType(AccountScreen), findsOneWidget);
  });

  testWidgets('account deletion asks for confirmation and can be cancelled', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.deleteAccount);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'secret123');
    await tester.tap(find.widgetWithText(FilledButton, 'Request deletion'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(harness.auth.calls, isEmpty);

    await tester.tap(find.widgetWithText(FilledButton, 'Request deletion'));
    await tester.pumpAndSettle();
    await tester.tap(
      find.widgetWithText(FilledButton, 'Request deletion').last,
    );
    await tester.pumpAndSettle();
    expect(harness.auth.calls, ['delete:secret123']);
    expect(find.textContaining('Deletion scheduled for'), findsOneWidget);

    await tester.tap(find.text('Cancel deletion request'));
    await tester.pumpAndSettle();
    expect(harness.auth.calls.last, 'cancel');
    expect(find.text('Request deletion'), findsOneWidget);
  });

  testWidgets('lesson bookmark, note and transcript; saved list on home', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.lesson('python-1', 'intro'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Transcript'));
    await tester.pumpAndSettle();
    expect(find.text('We meet Python.'), findsOneWidget);

    await tester.tap(find.byTooltip('Save lesson'));
    await tester.pumpAndSettle();
    expect(harness.learning.progress.last, 'intro:bookmark=true');
    expect(find.byTooltip('Remove from saved'), findsOneWidget);

    await tester.tap(find.byTooltip('Add a note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'Indentation matters');
    await tester.tap(find.text('Save note'));
    await tester.pumpAndSettle();
    expect(harness.learning.progress.last, 'intro:note=Indentation matters');
    expect(find.text('Indentation matters'), findsOneWidget);

    go(tester, AppPaths.home);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Saved lessons'), 200);
    expect(find.text('Saved lessons'), findsOneWidget);
  });

  testWidgets('certificates: course page links to the list; empty state', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.course('python-1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('You earned this course’s certificate'));
    await tester.pumpAndSettle();
    expect(find.byType(CertificateCard), findsOneWidget);
    expect(find.text('CERT-7K2Q'), findsOneWidget);
    expect(find.text('Verify online'), findsOneWidget);

    harness.certificates.items = [];
    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();
    expect(find.text('No certificates yet'), findsOneWidget);
  });

  testWidgets('learning paths: strip in catalog opens the ordered path', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    expect(find.byType(LearningPathsStrip), findsOneWidget);
    await tester.tap(find.text('Grade 1 Path'));
    await tester.pumpAndSettle();
    expect(find.byType(LearningPathScreen), findsOneWidget);
    // Unknown ids (not in the catalog) are skipped, not crashed on.
    expect(find.text('Python from the Beginning'), findsOneWidget);
    expect(find.text('1 course · 32 min'), findsOneWidget);
    await tester.tap(find.text('Python from the Beginning'));
    await tester.pumpAndSettle();
    expect(find.text('Curriculum'), findsOneWidget);

    // Searching hides the strip to focus on results.
    go(tester, AppPaths.courses);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'py');
    await tester.pumpAndSettle();
    expect(find.byType(LearningPathsStrip), findsNothing);
  });

  testWidgets('exam: hub → start → answer all types → submit → review', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.tap(find.text('Exams'));
    await tester.pumpAndSettle();
    expect(find.text('Intro practice'), findsOneWidget);
    await tester.tap(find.text('Python from the Beginning').first);
    await tester.pumpAndSettle();
    expect(find.text('2 attempts left'), findsOneWidget);

    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(harness.assessments.started, hasLength(1));
    expect(find.text('Question 1 of 3'), findsWidgets);

    await tester.tap(find.text('Shows output'));
    await tester.pump(const Duration(seconds: 2)); // debounced autosave
    expect(harness.assessments.saves.last, {11: 0});

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('int'));
    await tester.pump();
    await tester.tap(find.text('str'));
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'def');
    await tester.pump();
    await tester.tap(find.text('Submit'));
    await tester.pumpAndSettle();
    expect(
      find.text('You can’t change them after submitting.'),
      findsOneWidget,
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Submit').last);
    await tester.pumpAndSettle();

    expect(harness.assessments.submits.single, {
      11: 0,
      12: [0, 1],
      13: 'def',
    });
    expect(find.text('You passed!'), findsOneWidget);
    expect(find.text('3 of 3 correct'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('def starts a function.'), 200);
    expect(find.text('def starts a function.'), findsOneWidget);
  });

  testWidgets('exam: unanswered warning, failed result offers retry', (
    tester,
  ) async {
    final harness = Harness();
    harness.assessments.reviewAllowed = false;
    await harness.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Finish'));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 questions are unanswered.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Submit'));
    await tester.pumpAndSettle();
    expect(find.text('Not passed this time'), findsOneWidget);
    expect(
      find.textContaining('hasn’t released the correct answers'),
      findsOneWidget,
    );
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets('exam: timer counts down and auto-submits at zero', (
    tester,
  ) async {
    final harness = Harness();
    harness.assessments
      ..durationMinutes = 1
      ..secondsLeft = 3;
    await harness.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    expect(find.textContaining('The timer starts'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.text('00:03'), findsOneWidget);
    await tester.tap(find.text('Shows output'));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(harness.assessments.submits.single, {11: 0});
    expect(
      find.text('Time’s up. Your answers were submitted.'),
      findsOneWidget,
    );
  });

  testWidgets('exam: sequential + required answers; save failure is visible', (
    tester,
  ) async {
    final harness = Harness();
    harness.assessments
      ..allowNavigation = false
      ..requireAllAnswers = true
      ..failSaves = true;
    await harness.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    expect(
      find.text('Questions are answered in order; you can’t go back.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Previous question'), findsNothing);
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Next'))
          .onPressed,
      isNull,
    );
    await tester.tap(find.text('Shows output'));
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
    expect(find.textContaining('aren’t saved yet'), findsOneWidget);
    harness.assessments.failSaves = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.textContaining('aren’t saved yet'), findsNothing);
    expect(harness.assessments.saves.last, {11: 0});
  });

  testWidgets('exam: a draft resumes; blocked policy explains why', (
    tester,
  ) async {
    final harness = Harness();
    harness.assessments.draft = const ExamDraft(
      id: 77,
      answers: {11: 1},
      currentIndex: 1,
    );
    await harness.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Resume where you left off'));
    await tester.pumpAndSettle();
    expect(harness.assessments.started, isEmpty);
    expect(find.text('Which are Python types?'), findsOneWidget);

    final blocked = Harness();
    blocked.assessments.policy = const ExamPolicy(
      canAttempt: false,
      blockedReason: 'attempt_limit',
    );
    await blocked.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    expect(find.text('You’ve used all your attempts.'), findsOneWidget);
    expect(find.text('Start'), findsNothing);
  });

  testWidgets('lesson practice opens the quiz; course page links the exam', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.lesson('python-1', 'intro'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Intro practice'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Intro practice'));
    await tester.pumpAndSettle();
    expect(find.byType(ExamScreen), findsOneWidget);
    expect(find.text('Intro practice'), findsWidgets);

    expect(harness.assessments.started, isEmpty);
    await tester.tap(find.text('Start'));
    await tester.pumpAndSettle();
    expect(
      harness.assessments.started.single,
      const ExamRef.quiz('python-1', 'intro', 9),
    );

    go(tester, AppPaths.course('python-1'));
    await tester.pumpAndSettle();
    expect(find.text('Course exam'), findsOneWidget);
  });

  testWidgets('assignment: lesson → detail → submit text → status', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.lesson('python-1', 'intro'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Write a program'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Write a program'));
    await tester.pumpAndSettle();
    expect(find.text('Print your name.'), findsOneWidget);

    await tester.tap(find.text('Submit work'));
    await tester.pumpAndSettle();
    expect(find.text('Write an answer or attach a file.'), findsOneWidget);
    expect(harness.assignments.submissions, isEmpty);

    await tester.enterText(find.byType(TextField), 'print("Mona")');
    await tester.tap(find.text('Submit work'));
    await tester.pumpAndSettle();
    expect(harness.assignments.submissions.single.$1, 'print("Mona")');
    expect(find.text('Your submission'), findsOneWidget);
    expect(find.text('Submit again'), findsOneWidget);
  });

  testWidgets('assignments tab lists work and opens it', (tester) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.tap(find.text('Exams'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Assignments'));
    await tester.pumpAndSettle();
    expect(find.textContaining('To do'), findsOneWidget);
    await tester.tap(find.text('Write a program'));
    await tester.pumpAndSettle();
    expect(find.text('Submit work'), findsOneWidget);
  });

  testWidgets('lesson questions: ask, reply, edit, delete; report others', (
    tester,
  ) async {
    final harness = Harness();
    const target = DiscussionTarget.lesson('python-1', 'intro');
    harness.community.posts[target] = [
      const Comment(
        id: 1,
        content: 'Why indentation?',
        authorName: 'Omar',
        authorRole: 'student',
      ),
      const Comment(
        id: 2,
        content: 'Because blocks.',
        authorName: 'Ahmed',
        authorRole: 'teacher',
      ),
    ];
    await harness.pump(tester);
    go(tester, AppPaths.discussion(target));
    await tester.pumpAndSettle();
    expect(find.text('Teacher'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'What is a list?');
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('What is a list?'), findsOneWidget);

    // Edit our own post.
    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit').last);
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'What is a Python list?',
    );
    await tester.pump(); // The Send button enables on the next frame.
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    expect(find.text('What is a Python list?'), findsOneWidget);
    expect(find.textContaining('edited'), findsOneWidget);

    // Reply to Omar.
    await tester.tap(find.text('Reply').at(1));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byType(TextField).last,
      'Python uses it for blocks.',
    );
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Send'));
    await tester.pumpAndSettle();
    expect(find.text('Python uses it for blocks.'), findsOneWidget);

    // Report someone else's post.
    await tester.tap(find.byTooltip('More actions').at(1));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Report').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Spam'));
    await tester.pumpAndSettle();
    expect(harness.community.reports.single, (1, 'spam'));

    // Delete our own post.
    await tester.tap(find.byTooltip('More actions').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete').last);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('What is a Python list?'), findsNothing);
  });

  testWidgets('closed lesson questions hide the composer', (tester) async {
    final harness = Harness();
    harness.community.enabled = false;
    await harness.pump(tester);
    go(
      tester,
      AppPaths.discussion(const DiscussionTarget.lesson('python-1', 'intro')),
    );
    await tester.pumpAndSettle();
    expect(find.text('Questions are closed for this lesson.'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('reviews: validate, submit for moderation, then delete', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.course('python-1'));
    await tester.pumpAndSettle();
    expect(find.text('Reviews', skipOffstage: false), findsOneWidget);
    go(tester, AppPaths.reviews('python-1'));
    await tester.pumpAndSettle();
    expect(
      find.text('Clear and well paced.', skipOffstage: false),
      findsOneWidget,
    );

    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(
      find.text('Choose a rating and write at least 10 characters.'),
      findsOneWidget,
    );

    await tester.tap(find.byTooltip('5 stars'));
    await tester.enterText(find.byType(TextField), 'Loved the examples.');
    await tester.tap(find.text('Submit review'));
    await tester.pumpAndSettle();
    expect(harness.community.savedReviews.single, (5, 'Loved the examples.'));
    expect(find.text('Waiting for moderation'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(harness.community.own, isNull);
    expect(find.text('Rate this course'), findsOneWidget);
  });

  testWidgets('plan: home entry, sections, goal progress and add', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.scrollUntilVisible(
      find.text('My plan'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('My plan'), findsOneWidget);
    go(tester, AppPaths.plan);
    await tester.pumpAndSettle();
    expect(find.text('Variables'), findsOneWidget);
    expect(find.text('45 min of 2 h'), findsOneWidget);
    expect(find.text('Live review'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Finish Python'), 200);
    expect(
      find.text('الحلقات', skipOffstage: false),
      findsNothing,
    ); // English UI
    expect(find.text('Loops'), findsOneWidget);

    await tester.tap(find.byTooltip('Add one'));
    await tester.pumpAndSettle();
    expect(harness.planning.saved.single.single.current, 2);
    expect(find.text('2 / 3 · Lessons'), findsOneWidget);

    harness.planning.failSave = true;
    await tester.tap(find.byTooltip('Add one'));
    await tester.pumpAndSettle();
    expect(find.text('2 / 3 · Lessons'), findsOneWidget); // rolled back

    harness.planning.failSave = false;
    await tester.tap(find.text('Add goal'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Study days');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(harness.planning.goals, hasLength(2));
    expect(harness.planning.goals.last.target, 5);
  });

  testWidgets('support: create request, reply, closed request is read-only', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Help & support'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Help & support'));
    await tester.pumpAndSettle();
    expect(find.text('Video does not load'), findsOneWidget);

    await tester.tap(find.text('New request'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('At least 5 characters.'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).first, 'Cannot log in');
    await tester.enterText(
      find.byType(TextFormField).last,
      'The app says my password is wrong.',
    );
    await tester.tap(find.text('Send'));
    await tester.pumpAndSettle();
    expect(find.text('The app says my password is wrong.'), findsOneWidget);

    await tester.enterText(
      find.byType(TextField),
      'I reset it and it works now.',
    );
    await tester.tap(find.byTooltip('Send'));
    await tester.pumpAndSettle();
    expect(find.text('I reset it and it works now.'), findsOneWidget);

    go(tester, AppPaths.ticket('T-0'));
    await tester.pumpAndSettle();
    expect(find.textContaining('This request is closed'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('notification settings save each change and roll back on error', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    go(tester, AppPaths.notificationSettings);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Quiet hours'));
    await tester.pumpAndSettle();
    expect(harness.support.savedSettings.single.quietHours, isTrue);
    expect(find.text('22:00'), findsOneWidget);

    harness.support.failSettings = true;
    await tester.tap(find.text('Course updates'));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'Course updates'),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('login links to website registration when configured', (
    tester,
  ) async {
    await Harness(user: null).pump(tester);
    expect(find.text('Register on the website'), findsOneWidget);
  });

  testWidgets('restore failure offers retry instead of signing out', (
    tester,
  ) async {
    final harness = Harness();
    harness.auth.restoreError = AppFailure(kind: FailureKind.network);
    await harness.pump(tester);
    expect(
      find.text('Check your internet connection and try again.'),
      findsOneWidget,
    );
    harness.auth.restoreError = null;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Continue learning'), findsOneWidget);
  });

  testWidgets('catalog filters, course detail, enroll and locked lessons', (
    tester,
  ) async {
    final harness = Harness();
    harness.learning.value = const LearningOverview();
    await harness.pump(tester);
    await tester.tap(find.text('Courses'));
    await tester.pumpAndSettle();
    // The live-region results label (the paths strip also counts courses).
    final results = find.descendant(
      of: find.byWidgetPredicate(
        (w) => w is Semantics && w.properties.liveRegion == true,
      ),
      matching: find.byType(Text),
    );
    expect(tester.widget<Text>(results).data, '2 courses');

    await tester.tap(find.widgetWithText(ChoiceChip, 'Free'));
    await tester.pumpAndSettle();
    expect(find.text('1 course'), findsOneWidget);
    expect(find.text('Web development'), findsNothing);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pumpAndSettle();
    expect(find.text('No matching courses'), findsOneWidget);
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Python from the Beginning'));
    await tester.pumpAndSettle();
    expect(find.text('Curriculum'), findsOneWidget);
    await tester.tap(find.text('Enroll for free'));
    await tester.pumpAndSettle();
    expect(harness.catalog.enrollments, 1);
    // Dismiss the confirmation so it doesn't cover the last lesson row.
    tester
        .state<ScaffoldMessengerState>(find.byType(ScaffoldMessenger))
        .hideCurrentSnackBar();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(find.text('Conditions'), 200);
    // Clear the bottom navigation bar, which overlaps the viewport's edge.
    await tester.drag(
      find.byType(CustomScrollView).last,
      const Offset(0, -200),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Conditions'));
    await tester.pumpAndSettle();
    expect(find.textContaining('isn’t available yet'), findsOneWidget);
  });

  testWidgets('paid courses explain subscription access', (tester) async {
    await Harness().pump(tester);
    go(tester, AppPaths.course('web-1'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('included in TIBYAN subscriptions'),
      findsOneWidget,
    );
    expect(find.text('Enroll for free'), findsNothing);
  });

  testWidgets('notifications badge, mark read and rollback on failure', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    expect(find.widgetWithText(Badge, '1'), findsOneWidget);
    await tester.tap(find.text('Notifications'));
    await tester.pumpAndSettle();
    expect(find.text('New lesson'), findsOneWidget);

    harness.notifications.failMarkRead = true;
    await tester.tap(find.text('New lesson'));
    await tester.pumpAndSettle();
    expect(
      find.text(
        'The service is temporarily unavailable. Please try again later.',
      ),
      findsOneWidget,
    );
    expect(find.byTooltip('Mark all read'), findsOneWidget);

    await tester.tap(find.byTooltip('Mark all read'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('Mark all read'), findsNothing);
  });

  testWidgets('Arabic + dark preferences persist and flip layout to RTL', (
    tester,
  ) async {
    final harness = Harness();
    await harness.pump(tester);
    await tester.tap(find.text('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Preferences'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('العربية'));
    await tester.tap(find.text('العربية'));
    await tester.pumpAndSettle();
    final title = find.text('التفضيلات');
    expect(title, findsOneWidget);
    expect(Directionality.of(tester.element(title)), TextDirection.rtl);
    expect(Theme.of(tester.element(title)).brightness, Brightness.dark);
    expect(harness.prefs.value.language, AppLanguage.arabic);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.text('حسابي'), findsWidgets);
  });

  testWidgets('recovers explicitly from a preference read failure', (
    tester,
  ) async {
    final harness = Harness();
    harness.prefs.failLoad = true;
    await harness.pump(tester);
    expect(find.text('We couldn’t load your preferences'), findsOneWidget);
    harness.prefs.failLoad = false;
    await tester.tap(find.text('Try again'));
    await tester.pumpAndSettle();
    expect(find.text('Continue learning'), findsOneWidget);
  });

  testWidgets('unknown route offers a safe return home', (tester) async {
    await Harness().pump(tester);
    go(tester, '/missing');
    await tester.pumpAndSettle();
    expect(find.text('Page not found'), findsOneWidget);
    await tester.tap(find.text('Go to home'));
    await tester.pumpAndSettle();
    expect(find.text('Continue learning'), findsOneWidget);
  });

  testWidgets('system appearance follows platform brightness', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await Harness().pump(tester);
    final anchor = find.text('Continue learning');
    expect(Theme.of(tester.element(anchor)).brightness, Brightness.dark);
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpAndSettle();
    expect(Theme.of(tester.element(anchor)).brightness, Brightness.light);
  });

  for (final size in [
    const Size(320, 640),
    const Size(390, 844),
    const Size(1024, 768),
  ]) {
    testWidgets('Arabic, 2x text: every main screen lays out at $size', (
      tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final harness = Harness(
        preferences: const AppPreferences(language: AppLanguage.arabic),
      );
      await harness.pump(tester);
      for (final path in [
        AppPaths.home,
        AppPaths.courses,
        AppPaths.course('python-1'),
        AppPaths.lesson('python-1', 'intro'),
        AppPaths.notifications,
        AppPaths.account,
        AppPaths.settings,
        AppPaths.subscription,
        AppPaths.profile,
        AppPaths.password,
        AppPaths.deleteAccount,
        AppPaths.certificates,
        AppPaths.path('grade-1'),
        AppPaths.assessments,
        AppPaths.exam(const ExamRef.exam('python-1')),
        AppPaths.assignment(FakeAssignmentRepository.ref),
        AppPaths.discussion(const DiscussionTarget.lesson('python-1', 'intro')),
        AppPaths.reviews('python-1'),
        AppPaths.plan,
        AppPaths.support,
        AppPaths.newTicket,
        AppPaths.ticket('T-1'),
        AppPaths.notificationSettings,
      ]) {
        go(tester, path);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: path);
      }
    });
  }

  testWidgets('an exam in progress fits 320px at 2x Arabic and is accessible', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final semantics = tester.ensureSemantics();
    final harness = Harness(
      preferences: const AppPreferences(language: AppLanguage.arabic),
    );
    harness.assessments
      ..durationMinutes = 30
      ..secondsLeft = 1800;
    await harness.pump(tester);
    go(tester, AppPaths.exam(const ExamRef.exam('python-1')));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('ابدأ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ابدأ'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('30:00'), findsOneWidget);
    for (final question in examQuestions) {
      expect(tester.takeException(), isNull, reason: 'question ${question.id}');
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      if (question != examQuestions.last) {
        await tester.tap(find.text('التالي'));
        await tester.pump(const Duration(milliseconds: 500));
      }
    }
    semantics.dispose();
  });

  testWidgets('signed-out login screen also lays out at 2x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await Harness(user: null).pump(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('main screens meet Android accessibility guidelines', (
    tester,
  ) async {
    final semantics = tester.ensureSemantics();
    try {
      final harness = Harness(user: null);
      await harness.pump(tester);
      Future<void> check() async {
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      await check(); // login
      await tester.enterText(
        find.byType(TextFormField).at(0),
        'mona@example.com',
      );
      await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
      await tester.tap(find.text('Sign in'));
      await tester.pumpAndSettle();
      for (final path in [
        AppPaths.home,
        AppPaths.courses,
        AppPaths.course('python-1'),
        AppPaths.lesson('python-1', 'intro'),
        AppPaths.notifications,
        AppPaths.account,
        AppPaths.subscription,
        AppPaths.profile,
        AppPaths.password,
        AppPaths.deleteAccount,
        AppPaths.certificates,
        AppPaths.path('grade-1'),
        AppPaths.assessments,
        AppPaths.exam(const ExamRef.exam('python-1')),
        AppPaths.assignment(FakeAssignmentRepository.ref),
        AppPaths.discussion(const DiscussionTarget.lesson('python-1', 'intro')),
        AppPaths.reviews('python-1'),
        AppPaths.plan,
        AppPaths.support,
        AppPaths.newTicket,
        AppPaths.ticket('T-1'),
        AppPaths.notificationSettings,
      ]) {
        go(tester, path);
        await tester.pumpAndSettle();
        await check();
      }
    } finally {
      semantics.dispose();
    }
  });
}
