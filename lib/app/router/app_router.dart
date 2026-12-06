import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/l10n/generated/app_localizations.dart';
import '../../core/widgets/app_status_view.dart';
import '../../core/widgets/responsive_content.dart';
import '../../features/assessments/domain/assessment.dart';
import '../../features/assessments/presentation/assessments_screen.dart';
import '../../features/assessments/presentation/exam_screen.dart';
import '../../features/assignments/domain/assignment.dart';
import '../../features/assignments/presentation/assignments.dart';
import '../../features/auth/domain/app_user.dart';
import '../../features/planning/presentation/plan_screen.dart';
import '../../features/support/presentation/support_screens.dart';
import '../../features/community/domain/community.dart';
import '../../features/community/presentation/discussion_screen.dart';
import '../../features/community/presentation/reviews_screen.dart';
import '../../features/auth/presentation/account_forms.dart';
import '../../features/auth/presentation/account_screen.dart';
import '../../features/auth/presentation/forced_password_screen.dart';
import '../../features/auth/presentation/forgot_password_screen.dart';
import '../../features/auth/presentation/gate_screens.dart';
import '../../features/auth/presentation/login_screen.dart';
import '../../features/auth/presentation/session_controller.dart';
import '../../features/catalog/presentation/catalog_screen.dart';
import '../../features/certificates/presentation/certificates.dart';
import '../../features/catalog/presentation/course_detail_screen.dart';
import '../../features/catalog/presentation/learning_paths.dart';
import '../../features/home/presentation/home_screen.dart';
import '../../features/learning/presentation/lesson_screen.dart';
import '../../features/notifications/presentation/notifications_screen.dart';
import '../../features/settings/presentation/settings_screen.dart';
import '../../features/subscription/presentation/subscription_screen.dart';
import '../dependencies.dart';
import 'app_shell.dart';

abstract final class AppPaths {
  static const splash = '/splash';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const newPassword = '/new-password';
  static const restricted = '/restricted';
  static const home = '/home';
  static const courses = '/courses';
  static const notifications = '/notifications';
  static const assessments = '/assessments';
  static const plan = '/plan';
  static const support = '/support';
  static const newTicket = '/support/new';
  static const notificationSettings = '/notification-settings';
  static String ticket(String id) => '/support/${Uri.encodeComponent(id)}';
  static const account = '/account';
  static const settings = '/account/settings';
  static const subscription = '/account/subscription';
  static const profile = '/account/profile';
  static const password = '/account/password';
  static const deleteAccount = '/account/delete';
  static const certificates = '/account/certificates';

  static String exam(ExamRef ref) => ref.kind == ExamKind.exam
      ? '/exam/${Uri.encodeComponent(ref.courseId)}'
      : '/quiz/${Uri.encodeComponent(ref.courseId)}/${Uri.encodeComponent(ref.lessonId!)}/${ref.quizId}';
  static String assignment(AssignmentRef ref) =>
      '/assignment/${Uri.encodeComponent(ref.courseId)}/${Uri.encodeComponent(ref.lessonId)}/${ref.id}';
  static String discussion(DiscussionTarget t) => t.lessonId == null
      ? '/discussion/${Uri.encodeComponent(t.courseId)}'
      : '/discussion/${Uri.encodeComponent(t.courseId)}/${Uri.encodeComponent(t.lessonId!)}';
  static String reviews(String courseId) =>
      '/reviews/${Uri.encodeComponent(courseId)}';
  static String path(String id) => '/paths/${Uri.encodeComponent(id)}';
  static String course(String id) => '/courses/${Uri.encodeComponent(id)}';
  static String lesson(String courseId, String lessonId) =>
      '${course(courseId)}/lessons/${Uri.encodeComponent(lessonId)}';
}

const _guestPaths = {AppPaths.login, AppPaths.forgotPassword};

/// Single source of navigation truth: where the session allows [location].
/// Null keeps the requested location.
String? sessionRedirect(AsyncValue<AppUser?> session, String location) {
  if (session.isLoading || session.hasError) {
    return location == AppPaths.splash ? null : AppPaths.splash;
  }
  final user = session.value;
  final String? gate = switch (user) {
    null => _guestPaths.contains(location) ? location : AppPaths.login,
    AppUser(mustChangePassword: true) => AppPaths.newPassword,
    AppUser(canLearn: false) => AppPaths.restricted,
    _ => null,
  };
  if (gate != null) return gate == location ? null : gate;
  // A learner never sits on a gate screen.
  const gates = {
    ..._guestPaths,
    AppPaths.splash,
    AppPaths.newPassword,
    AppPaths.restricted,
  };
  return gates.contains(location) || location == '/' ? AppPaths.home : null;
}

final _rootKey = GlobalKey<NavigatorState>();

final appRouterProvider = Provider<GoRouter>((ref) {
  final config = ref.watch(appConfigProvider);
  final refresh = ValueNotifier(0);
  ref.listen(sessionControllerProvider, (_, _) => refresh.value++);
  final router = GoRouter(
    navigatorKey: _rootKey,
    initialLocation: AppPaths.home,
    refreshListenable: refresh,
    redirect: (context, state) => sessionRedirect(
      ref.read(sessionControllerProvider),
      state.matchedLocation,
    ),
    routes: [
      GoRoute(path: AppPaths.splash, builder: (_, _) => const SplashScreen()),
      GoRoute(
        path: AppPaths.login,
        builder: (context, _) => LoginScreen(
          onForgotPassword: () => context.push(AppPaths.forgotPassword),
          registerUrl: config.websitePage('register'),
        ),
      ),
      GoRoute(
        path: AppPaths.forgotPassword,
        builder: (context, _) => ForgotPasswordScreen(
          onBack: () =>
              context.canPop() ? context.pop() : context.go(AppPaths.login),
        ),
      ),
      GoRoute(
        path: AppPaths.newPassword,
        builder: (_, _) => const ForcedPasswordScreen(),
      ),
      GoRoute(
        path: AppPaths.restricted,
        builder: (_, _) => Consumer(
          builder: (context, ref, _) {
            final user = ref.watch(sessionControllerProvider).value;
            return user == null
                ? const SizedBox.shrink()
                : RestrictedScreen(user: user);
          },
        ),
      ),
      // Lessons cover the navigation bar for focused, full-screen study.
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/courses/:courseId/lessons/:lessonId',
        builder: (context, state) {
          final courseId = state.pathParameters['courseId']!;
          return LessonScreen(
            courseId: courseId,
            lessonId: state.pathParameters['lessonId']!,
            onOpenLesson: (lessonId) =>
                context.pushReplacement(AppPaths.lesson(courseId, lessonId)),
            onOpenAssignment: (id) => context.push(
              AppPaths.assignment(
                AssignmentRef(courseId, state.pathParameters['lessonId']!, id),
              ),
            ),
            onOpenQuestions: () => context.push(
              AppPaths.discussion(
                DiscussionTarget.lesson(
                  courseId,
                  state.pathParameters['lessonId']!,
                ),
              ),
            ),
            onOpenPractice: (quizId) => context.push(
              AppPaths.exam(
                ExamRef.quiz(
                  courseId,
                  state.pathParameters['lessonId']!,
                  quizId,
                ),
              ),
            ),
          );
        },
      ),
      // Exams also cover the navigation bar: one focused task at a time.
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/exam/:courseId',
        builder: (context, state) => ExamScreen(
          exam: ExamRef.exam(state.pathParameters['courseId']!),
          onOpenCertificates: () => context.push(AppPaths.certificates),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/discussion/:courseId',
        builder: (_, state) => DiscussionScreen(
          target: DiscussionTarget.course(state.pathParameters['courseId']!),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/discussion/:courseId/:lessonId',
        builder: (_, state) => DiscussionScreen(
          target: DiscussionTarget.lesson(
            state.pathParameters['courseId']!,
            state.pathParameters['lessonId']!,
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: AppPaths.plan,
        builder: (context, _) => PlanScreen(
          onOpenLesson: (courseId, lessonId) =>
              context.push(AppPaths.lesson(courseId, lessonId)),
          onOpenCourse: (id) => context.push(AppPaths.course(id)),
          onOpenAssessments: () => context.go(AppPaths.assessments),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: AppPaths.notificationSettings,
        builder: (_, _) => const NotificationSettingsScreen(),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: AppPaths.support,
        builder: (context, _) => SupportScreen(
          onOpen: (id) => context.push(AppPaths.ticket(id)),
          onCreate: () => context.push(AppPaths.newTicket),
        ),
        routes: [
          GoRoute(
            parentNavigatorKey: _rootKey,
            path: 'new',
            builder: (context, _) => NewTicketScreen(
              onCreated: (id) => context.pushReplacement(AppPaths.ticket(id)),
            ),
          ),
          GoRoute(
            parentNavigatorKey: _rootKey,
            path: ':ticketId',
            builder: (_, state) =>
                TicketScreen(ticketId: state.pathParameters['ticketId']!),
          ),
        ],
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/reviews/:courseId',
        builder: (_, state) =>
            ReviewsScreen(courseId: state.pathParameters['courseId']!),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/assignment/:courseId/:lessonId/:id',
        redirect: (_, state) =>
            int.tryParse(state.pathParameters['id']!) == null
            ? AppPaths.assessments
            : null,
        builder: (context, state) => AssignmentScreen(
          assignment: AssignmentRef(
            state.pathParameters['courseId']!,
            state.pathParameters['lessonId']!,
            int.parse(state.pathParameters['id']!),
          ),
        ),
      ),
      GoRoute(
        parentNavigatorKey: _rootKey,
        path: '/quiz/:courseId/:lessonId/:quizId',
        redirect: (_, state) =>
            int.tryParse(state.pathParameters['quizId']!) == null
            ? AppPaths.assessments
            : null,
        builder: (context, state) => ExamScreen(
          exam: ExamRef.quiz(
            state.pathParameters['courseId']!,
            state.pathParameters['lessonId']!,
            int.parse(state.pathParameters['quizId']!),
          ),
        ),
      ),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => AppShell(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.home,
                builder: (context, _) => HomeScreen(
                  onOpenCourse: (id) => context.push(AppPaths.course(id)),
                  onOpenLesson: (courseId, lessonId) =>
                      context.push(AppPaths.lesson(courseId, lessonId)),
                  onBrowse: () => context.go(AppPaths.courses),
                  onOpenPlan: () => context.push(AppPaths.plan),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            initialLocation: AppPaths.courses,
            routes: [
              GoRoute(
                path: '/paths/:pathId',
                builder: (context, state) => LearningPathScreen(
                  pathId: state.pathParameters['pathId']!,
                  onOpenCourse: (id) => context.push(AppPaths.course(id)),
                ),
              ),
              GoRoute(
                path: AppPaths.courses,
                builder: (context, _) => CatalogScreen(
                  onOpenCourse: (id) => context.push(AppPaths.course(id)),
                  onOpenPath: (id) => context.push(AppPaths.path(id)),
                ),
                routes: [
                  GoRoute(
                    path: ':courseId',
                    builder: (context, state) {
                      final courseId = state.pathParameters['courseId']!;
                      return CourseDetailScreen(
                        courseId: courseId,
                        onOpenLesson: (lessonId) =>
                            context.push(AppPaths.lesson(courseId, lessonId)),
                        onOpenCertificates: () =>
                            context.push(AppPaths.certificates),
                        onOpenExam: () =>
                            context.push(AppPaths.exam(ExamRef.exam(courseId))),
                        onOpenDiscussion: () => context.push(
                          AppPaths.discussion(
                            DiscussionTarget.course(courseId),
                          ),
                        ),
                        onOpenReviews: () =>
                            context.push(AppPaths.reviews(courseId)),
                      );
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.assessments,
                builder: (context, _) => AssessmentsScreen(
                  onOpen: (exam) => context.push(AppPaths.exam(exam)),
                  onOpenAssignment: (assignment) =>
                      context.push(AppPaths.assignment(assignment)),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.notifications,
                builder: (_, _) => const NotificationsScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppPaths.account,
                builder: (context, _) => AccountScreen(
                  onOpenSettings: () => context.push(AppPaths.settings),
                  onOpenSubscription: () => context.push(AppPaths.subscription),
                  onOpenProfile: () => context.push(AppPaths.profile),
                  onOpenCertificates: () => context.push(AppPaths.certificates),
                  onOpenPassword: () => context.push(AppPaths.password),
                  onOpenDeleteAccount: () =>
                      context.push(AppPaths.deleteAccount),
                  onOpenNotificationSettings: () =>
                      context.push(AppPaths.notificationSettings),
                  onOpenSupport: () => context.push(AppPaths.support),
                ),
                routes: [
                  GoRoute(
                    path: 'settings',
                    builder: (_, _) => const SettingsScreen(),
                  ),
                  GoRoute(
                    path: 'profile',
                    builder: (_, _) => const ProfileScreen(),
                  ),
                  GoRoute(
                    path: 'password',
                    builder: (context, _) =>
                        ChangePasswordScreen(onDone: () => context.pop()),
                  ),
                  GoRoute(
                    path: 'delete',
                    builder: (_, _) => const DeleteAccountScreen(),
                  ),
                  GoRoute(
                    path: 'certificates',
                    builder: (_, _) => const CertificatesScreen(),
                  ),
                  GoRoute(
                    path: 'subscription',
                    builder: (_, _) => SubscriptionScreen(
                      manageUrl: config.websitePage('profile'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) {
      final l10n = AppLocalizations.of(context);
      return Scaffold(
        appBar: AppBar(),
        body: ResponsiveContent(
          child: AppStatusView(
            title: l10n.notFoundTitle,
            message: l10n.notFoundMessage,
            icon: Icons.explore_off_outlined,
            action: FilledButton(
              onPressed: () => context.go(AppPaths.home),
              child: Text(l10n.backHome),
            ),
          ),
        ),
      );
    },
  );
  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
