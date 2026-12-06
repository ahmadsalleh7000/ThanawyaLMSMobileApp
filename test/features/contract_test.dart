import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tebyan_mobile/app/router/app_router.dart';
import 'package:tebyan_mobile/core/config/app_config.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/core/network/api_client.dart';
import 'package:tebyan_mobile/core/network/json_read.dart';
import 'package:tebyan_mobile/features/subscription/data/api_subscription_repository.dart';
import 'package:tebyan_mobile/features/subscription/domain/subscription.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tebyan_mobile/features/assessments/data/api_assessment_repository.dart';
import 'package:tebyan_mobile/features/assessments/domain/assessment.dart';
import 'package:tebyan_mobile/features/assignments/data/api_assignment_repository.dart';
import 'package:tebyan_mobile/features/assignments/domain/assignment.dart';
import 'package:tebyan_mobile/features/auth/data/api_auth_repository.dart';
import 'package:tebyan_mobile/features/community/data/api_community_repository.dart';
import 'package:tebyan_mobile/features/community/domain/community.dart';
import 'package:tebyan_mobile/features/planning/data/api_planning_repository.dart';
import 'package:tebyan_mobile/features/support/data/api_support_repository.dart';
import 'package:tebyan_mobile/features/auth/domain/app_user.dart';
import 'package:tebyan_mobile/features/catalog/data/api_catalog_repository.dart';
import 'package:tebyan_mobile/features/certificates/data/api_certificate_repository.dart';
import 'package:tebyan_mobile/features/learning/data/api_learning_repository.dart';
import '../core/network/api_client_test.dart' show RecordingAdapter;
import '../support/fakes.dart';

/// Real responses captured from the Laravel API (token replaced).
Map<String, Object?> fixture(String name) =>
    jsonMap(jsonDecode(File('test/fixtures/$name').readAsStringSync()));

void main() {
  group('parsers accept real backend payloads', () {
    test('login user', () {
      final body = fixture('login.json');
      final user = parseUser(
        body['user'],
        paymentOnly: jsonBool(body['paymentOnly']),
      );
      expect(user.role, UserRole.student);
      expect(user.canLearn, isTrue);
      expect(user.initials, 'AS');
    });

    test('catalog view has lesson metadata without bodies', () {
      final courses = jsonMaps(
        fixture('courses_catalog.json')['data'],
      ).map(parseCourse);
      final course = courses.single;
      expect(course.id, 'python-1');
      expect(course.isFree, isTrue);
      expect(course.price, 0); // PHP sends int 0 for a float column
      expect(course.lessons, hasLength(3));
      expect(course.lessons.first.sections, isEmpty);
    });

    test('course detail exposes sections, documents and rules', () {
      final course = parseCourse(
        jsonMap(fixture('course_detail.json')['data']),
      );
      final intro = course.lesson('intro-python')!;
      expect(intro.hasContent, isTrue);
      expect(intro.isEmbeddedVideo, isFalse);
      expect(intro.sections.map((s) => s.type), contains('code'));
      final code = intro.sections.firstWhere((s) => s.type == 'code');
      expect(code.code, contains('print'));
      expect(code.expectedOutput, 'Hello, Ahmed');
      expect(intro.documents.first.mediaId, 1); // main lesson PDF first
      expect(course.units, hasLength(1));
    });

    test('learning overview tolerates PHP empty arrays for maps', () {
      final overview = parseOverview(fixture('me_learning.json'));
      expect(overview.enrolledIds, {'python-1'});
      expect(overview.completedLessons, isEmpty); // arrived as []
      final filled = parseOverview({
        'enrolledIds': ['c'],
        'completedLessons': {
          'c': ['a', 'b'],
        },
      });
      expect(filled.isCompleted('c', 'b'), isTrue);
    });

    test('learning summary keeps seven days in order', () {
      final summary = parseSummary(
        jsonMap(fixture('learning_summary.json')['data']),
      );
      expect(summary.weeklyActivity, hasLength(7));
      expect(
        summary.weeklyActivity.first.date.isBefore(
          summary.weeklyActivity.last.date,
        ),
        isTrue,
      );
    });

    test('unknown section types and page breaks degrade safely', () {
      expect(parseSection({'type': 'page_break'}), isNull);
      final unknown = parseSection({'type': 'hologram', 'content': 'oops'});
      expect(unknown!.type, 'hologram');
      expect(unknown.text, isNull);
    });
  });

  test('subscription status mirrors StudentSubscriptionController::show', () {
    final status = parseSubscription(
      jsonMap(fixture('subscription.json')['data']),
    );
    expect(status.state, SubscriptionState.active);
    expect(status.current?.planEn, 'Semester plan');
    expect(status.current?.gradeAr, 'الصف الأول الثانوي');
    expect(status.current?.endsAt?.toUtc(), DateTime.utc(2027, 1, 31));
    expect(status.upcoming, isNull);
    expect(status.pending?.amount, 450);
    expect(status.pending?.reviewNote, 'The receipt is unreadable.');
    // Unknown future states fall back safely instead of crashing.
    expect(
      parseSubscription({'state': 'paused', 'current': []}).state,
      SubscriptionState.none,
    );
  });

  test('caption times accept admin-entered formats; bad cues are dropped', () {
    expect(parseCueTime('5'), const Duration(seconds: 5));
    expect(
      parseCueTime('01:02.5'),
      const Duration(minutes: 1, seconds: 2, milliseconds: 500),
    );
    expect(
      parseCueTime('1:00:03,250'),
      const Duration(hours: 1, seconds: 3, milliseconds: 250),
    );
    expect(parseCueTime('abc'), isNull);
    final lesson = parseLesson({
      'id': 'x',
      'title': 'x',
      'captions': [
        {'start': '00:01', 'end': '00:03', 'text': 'Hello'},
        {'start': '00:05', 'end': '00:04', 'text': 'backwards'},
        {'start': 'bad', 'end': '00:09', 'text': 'bad'},
      ],
      'transcript': ['Para'],
    });
    expect(lesson.captions.single.text, 'Hello');
    expect(lesson.transcript, ['Para']);
  });

  test('learning overview reads notes and bookmarks per lesson', () {
    final overview = parseOverview({
      'lessonWorkspace': {
        'python-1.intro': {'note': 'n', 'isBookmarked': true},
      },
    });
    expect(overview.notesFor('python-1', 'intro').bookmarked, isTrue);
    expect(overview.notesFor('python-1', 'intro').note, 'n');
    expect(overview.notesFor('python-1', 'other').bookmarked, isFalse);
  });

  test('certificate payload mirrors CertificateController::payload', () {
    final certificate = parseCertificate({
      'valid': true,
      'status': 'verified',
      'id': 'CERT-1',
      'student': 'Mona',
      'courseId': 'python-1',
      'course': 'بايثون',
      'courseEn': 'Python',
      'issuedAt': '2026-11-20T10:00:00+00:00',
      'verificationUrl': 'https://tibyan.example/certificates/verify/CERT-1',
    })!;
    expect(certificate.courseId, 'python-1');
    expect(certificate.issuedAt.toUtc(), DateTime.utc(2026, 11, 20, 10));
    expect(parseCertificate({'id': 'x'}), isNull);
  });

  group('auth repository security behaviour', () {
    late MemoryTokenStore tokens;
    late RecordingAdapter adapter;
    late Dio dio;
    late ApiAuthRepository repository;
    setUp(() {
      tokens = MemoryTokenStore();
      adapter = RecordingAdapter();
      dio = createApiClient(
        config: AppConfig.parse(
          environment: 'production',
          apiBaseUrl: 'https://lms.example.test/api',
        ),
        tokenStore: tokens,
        languageCode: () => 'ar',
      )..httpClientAdapter = adapter;
      repository = ApiAuthRepository(dio, tokens);
    });
    tearDown(() => dio.close(force: true));

    test('no stored token means signed out without a request', () async {
      expect(await repository.restore(), isNull);
      expect(adapter.calls, 0);
    });

    test('a revoked token is cleared on restore', () async {
      tokens.token = 'revoked';
      adapter
        ..status = 401
        ..body = {'message': 'Unauthenticated.'};
      expect(await repository.restore(), isNull);
      expect(tokens.token, isNull);
    });

    test('a network failure during restore keeps the session', () async {
      tokens.token = 'valid';
      adapter
        ..status = 503
        ..body = {'message': 'down'};
      await expectLater(
        repository.restore(),
        throwsA(
          isA<AppFailure>().having((f) => f.kind, 'kind', FailureKind.server),
        ),
      );
      expect(tokens.token, 'valid');
    });

    test('login stores the issued token and sends device name', () async {
      adapter.body = fixture('login.json');
      final user = await repository.login(identity: ' a@b.c ', password: 'pw');
      expect(user.id, 1);
      expect(tokens.token, 'fixture-token');
      final sent = adapter.request!.data as Map<String, Object?>;
      expect(sent['identity'], 'a@b.c');
      expect(sent['device_name'], 'tebyan-mobile');
    });

    test(
      'logout clears the token even when the server is unreachable',
      () async {
        tokens.token = 't';
        adapter.status = 500;
        await repository.logout();
        expect(tokens.token, isNull);
      },
    );

    test('a stale 401 cannot discard a newer token', () async {
      tokens.token = 'new';
      expect(await repository.discardIfCurrent('old'), isFalse);
      expect(tokens.token, 'new');
      expect(await repository.discardIfCurrent('new'), isTrue);
      expect(tokens.token, isNull);
    });

    test('server denial messages survive only for 4xx', () async {
      tokens.token = 't';
      adapter
        ..status = 422
        ..body = {
          'message': 'Complete the required prerequisite courses first.',
        };
      final catalog = ApiCatalogRepository(dio);
      await expectLater(
        catalog.enroll('c'),
        throwsA(
          isA<AppFailure>().having(
            (f) => f.message,
            'message',
            'Complete the required prerequisite courses first.',
          ),
        ),
      );
      adapter
        ..status = 500
        ..body = {'message': 'SQLSTATE[HY000] secret detail'};
      await expectLater(
        catalog.enroll('c'),
        throwsA(isA<AppFailure>().having((f) => f.message, 'message', isNull)),
      );
    });

    test('API client reports 401 with the token that was sent', () async {
      String? rejected;
      final client = createApiClient(
        config: AppConfig.parse(
          environment: 'production',
          apiBaseUrl: 'https://lms.example.test/api',
        ),
        tokenStore: tokens..token = 'sent-token',
        languageCode: () => 'en',
        onUnauthorized: (token) => rejected = token,
      )..httpClientAdapter = (adapter..status = 401);
      addTearDown(() => client.close(force: true));
      await expectLater(
        client.get<Object?>('me/learning'),
        throwsA(isA<DioException>()),
      );
      expect(rejected, 'sent-token');
    });
  });

  group('session routing', () {
    const learner = AppUser(
      id: 1,
      name: 'a',
      email: 'a',
      role: UserRole.student,
    );
    test('every session state lands on exactly one allowed screen', () {
      expect(
        sessionRedirect(const AsyncLoading(), AppPaths.home),
        AppPaths.splash,
      );
      expect(
        sessionRedirect(const AsyncData(null), AppPaths.home),
        AppPaths.login,
      );
      expect(
        sessionRedirect(const AsyncData(null), AppPaths.forgotPassword),
        isNull,
      );
      expect(
        sessionRedirect(const AsyncData(learner), AppPaths.login),
        AppPaths.home,
      );
      expect(
        sessionRedirect(const AsyncData(learner), AppPaths.courses),
        isNull,
      );
      expect(
        sessionRedirect(
          const AsyncData(
            AppUser(
              id: 2,
              name: 'b',
              email: 'b',
              role: UserRole.student,
              mustChangePassword: true,
            ),
          ),
          AppPaths.courses,
        ),
        AppPaths.newPassword,
      );
      expect(
        sessionRedirect(
          const AsyncData(
            AppUser(id: 3, name: 'c', email: 'c', role: UserRole.teacher),
          ),
          AppPaths.home,
        ),
        AppPaths.restricted,
      );
    });
  });

  test('progress payload omits unset fields and clamps playback', () async {
    final adapter = RecordingAdapter();
    final dio = createApiClient(
      config: AppConfig.parse(
        environment: 'production',
        apiBaseUrl: 'https://lms.example.test/api',
      ),
      tokenStore: MemoryTokenStore(),
      languageCode: () => 'en',
    )..httpClientAdapter = adapter;
    addTearDown(() => dio.close(force: true));
    await ApiLearningRepository(
      dio,
    ).recordProgress('c 1', 'l/1', playbackSeconds: 999999);
    expect(adapter.request!.data, {'playback_seconds': 86400});
    expect(
      adapter.request!.uri.path,
      '/api/courses/c%201/lessons/l%2F1/workspace',
    );
  });

  group(
    'assessments (shapes from AssessmentController / LessonPracticeController)',
    () {
      test('answers survive the JSON round trip with string keys', () {
        final encoded = encodeAnswers({
          11: 0,
          12: [0, 2],
          13: 'def',
        });
        expect(encoded, {
          '11': 0,
          '12': [0, 2],
          '13': 'def',
        });
        expect(decodeAnswers(jsonDecode(jsonEncode(encoded))), {
          11: 0,
          12: [0, 2],
          13: 'def',
        });
        // PHP sends an empty answers map as [] — must not crash.
        expect(decodeAnswers(<Object?>[]), isEmpty);
      });

      test(
        'session parses types, draft timer and policy; skips bad questions',
        () {
          final session = parseSession(const ExamRef.exam('c1'), {
            'id': 5,
            'duration': 30,
            'passingScore': 60,
            'allowQuestionNavigation': false,
            'requireAllAnswers': true,
            'policy': {
              'canAttempt': false,
              'blockedReason': 'retry_delay',
              'retryAvailableAt': '2026-12-06T10:00:00Z',
              'attemptsRemaining': 1,
            },
            'questions': [
              {
                'id': 1,
                'type': 'multiple_choice',
                'prompt': 'A?',
                'options': ['x', 'y'],
              },
              {
                'id': 2,
                'type': 'multiple_select',
                'prompt': 'B?',
                'options': ['x', 'y'],
              },
              {
                'id': 3,
                'type': 'fill_in_blank',
                'prompt': 'C?',
                'options': null,
              },
              {
                'id': 4,
                'type': 'true_false',
                'prompt': 'D?',
                'options': ['True', 'False'],
              },
              {
                'id': 5,
                'type': 'multiple_choice',
                'prompt': 'no options',
                'options': <Object?>[],
              },
            ],
            'draft': {
              'id': 9,
              'answers': {
                '1': 1,
                '2': [1, 0],
              },
              'currentIndex': 1,
              'secondsLeft': 120,
            },
            'attempts': [
              {
                'id': 3,
                'score': 40.5,
                'passed': false,
                'submittedAt': '2026-12-01T10:00:00Z',
              },
            ],
          });
          expect(session.questions.map((q) => q.type), [
            QuestionType.single,
            QuestionType.multiple,
            QuestionType.text,
            QuestionType.single,
          ]);
          expect(session.allowNavigation, isFalse);
          expect(session.durationMinutes, 30);
          expect(session.policy.blockedReason, 'retry_delay');
          expect(session.draft!.secondsLeft, 120);
          expect(session.draft!.answers, {
            1: 1,
            2: [0, 1],
          });
          expect(session.attempts.single.score, 40.5);
        },
      );

      test(
        'quiz endpoints: payload under data, submit result under data.result',
        () async {
          final adapter = RecordingAdapter();
          final dio = createApiClient(
            config: AppConfig.parse(
              environment: 'production',
              apiBaseUrl: 'https://lms.example.test/api',
            ),
            tokenStore: MemoryTokenStore(),
            languageCode: () => 'en',
          )..httpClientAdapter = adapter;
          addTearDown(() => dio.close(force: true));
          final repo = ApiAssessmentRepository(dio);
          const quiz = ExamRef.quiz('c 1', 'l/1', 7);

          adapter.body = {
            'data': {'id': 7, 'questions': <Object?>[], 'draft': null},
          };
          expect((await repo.load(quiz)).id, 7);
          expect(
            adapter.request!.uri.path,
            '/api/courses/c%201/lessons/l%2F1/practice/7',
          );

          adapter.body = {
            'data': {
              'id': 7,
              'result': {
                'attemptId': 4,
                'score': 100,
                'correct': 1,
                'total': 1,
                'passed': true,
                'review': <Object?>[],
              },
            },
          };
          final result = await repo.submit(quiz, draftId: 9, answers: {1: 0});
          expect(result.passed, isTrue);
          expect(adapter.request!.method, 'POST');
          expect(
            adapter.request!.uri.path,
            '/api/courses/c%201/lessons/l%2F1/practice/7',
          );
          expect(adapter.request!.data, {
            'draft_id': 9,
            'answers': {'1': 0},
          });

          adapter.body = {
            'attemptId': 5,
            'score': 50,
            'correct': 1,
            'total': 2,
            'passed': false,
          };
          await repo.submit(const ExamRef.exam('c 1'), draftId: 2, answers: {});
          expect(
            adapter.request!.uri.path,
            '/api/courses/c%201/assessment/submit',
          );
        },
      );
    },
  );

  group('community and assignments', () {
    test('reviews: Laravel paginator keys plus meta summary', () {
      final page = parseReviewPage({
        'data': [
          {
            'id': 1,
            'name': 'Omar',
            'rating': 9,
            'comment': 'Great course!',
            'date': '2026-12-01T10:00:00Z',
          },
        ],
        'current_page': 1,
        'last_page': 3,
        'meta': {
          'averageRating': 4.5,
          'reviewCount': 17,
          'canReview': true,
          'ownReview': {
            'id': 2,
            'rating': 4,
            'comment': 'Nice examples.',
            'status': 'rejected',
            'moderationNote': 'Too short',
          },
        },
      });
      expect(page.lastPage, 3);
      expect(page.reviews.single.rating, 5); // clamped
      expect(page.average, 4.5);
      expect(page.own!.status, 'rejected');
      expect(
        parseReviewPage({
          'data': <Object?>[],
          'meta': {'ownReview': null},
        }).own,
        isNull,
      );
    });

    test('comments: nested replies, permissions, missing author', () {
      final comment = parseComment({
        'id': 1,
        'content': 'Why?',
        'author': {'id': 3, 'name': 'Omar', 'role': 'teacher'},
        'edited': true,
        'canEdit': false,
        'canDelete': true,
        'canReply': false,
        'replies': [
          {'id': 2, 'content': 'Because.', 'author': null},
        ],
      })!;
      expect(comment.authorRole, 'teacher');
      expect(comment.canReply, isFalse);
      expect(comment.replies.single.authorName, '');
    });

    test(
      'assignment submit is multipart with body and file; hub flattens submission',
      () async {
        final adapter = RecordingAdapter();
        final dio = createApiClient(
          config: AppConfig.parse(
            environment: 'production',
            apiBaseUrl: 'https://lms.example.test/api',
          ),
          tokenStore: MemoryTokenStore(),
          languageCode: () => 'en',
        )..httpClientAdapter = adapter;
        addTearDown(() => dio.close(force: true));
        final file = File(
          '${Directory.systemTemp.createTempSync().path}/work.txt',
        )..writeAsStringSync('hi');
        adapter.body = {
          'data': {
            'id': 4,
            'title': 'T',
            'status': 'submitted',
            'canSubmit': true,
            'submission': {'body': 'x', 'fileName': 'work.txt', 'score': null},
          },
        };
        final result = await ApiAssignmentRepository(dio).submit(
          const AssignmentRef('c 1', 'l/1', 4),
          body: '  answer  ',
          file: UploadFile(path: file.path, name: 'work.txt'),
        );
        expect(
          adapter.request!.uri.path,
          '/api/courses/c%201/lessons/l%2F1/assignments/4/submissions',
        );
        final form = adapter.request!.data as FormData;
        expect(form.fields.single.key, 'body');
        expect(form.fields.single.value, 'answer');
        expect(form.files.single.key, 'file');
        expect(result.submission!.fileName, 'work.txt');

        final hub = parseHubAssignment({
          'id': 4,
          'title': 'T',
          'course': {'id': 'c1', 'title': 'C'},
          'lesson': {'id': 'l1', 'title': 'L'},
          'status': 'graded',
          'score': 18.5,
          'feedback': 'Good',
          'submittedAt': '2026-12-01T10:00:00Z',
          'canOpen': true,
          'canSubmit': false,
        })!;
        expect(hub.assignment.submission!.score, 18.5);
        expect(hub.assignment.canSubmit, isFalse);
        expect(
          parseHubAssignment({
            'id': 1,
            'course': {'id': 'c'},
          }),
          isNull,
        );
      },
    );

    test('course discussion has no edit/delete/report endpoints', () {
      final repo = ApiCommunityRepository(Dio());
      expect(
        () => repo.delete(const DiscussionTarget.course('c'), 1),
        throwsUnsupportedError,
      );
    });
  });

  group('planning and support', () {
    test('calendar keeps upcoming items and recordings; only web links', () {
      final now = DateTime.utc(2026, 12, 5, 12);
      final events = parseEvents([
        {
          'id': 'a',
          'type': 'assignment',
          'date': '2026-12-01T10:00:00Z',
          'title': 'Old',
          'url': '/course-player/x',
        },
        {
          'id': 'b',
          'type': 'live_session',
          'date': '2026-12-01T10:00:00Z',
          'title': 'Rec',
          'url': 'https://lms.example/api/media/1/stream?signature=x',
          'isRecording': true,
        },
        {
          'id': 'c',
          'type': 'live_session',
          'date': '2026-12-06T18:00:00Z',
          'title': 'Live',
          'url': 'javascript:alert(1)',
        },
        {'id': 'd', 'type': 'lesson', 'date': 'nonsense', 'title': 'Bad'},
      ], now: now);
      expect(events.map((e) => e.id), ['b', 'c']);
      expect(events.first.url, startsWith('https://'));
      expect(events.last.url, isNull);
    });

    test('goals: unknown categories dropped, current clamped to target', () {
      final goals = parseGoals([
        {'id': 'g', 'category': 'lessons', 'target': 3, 'current': 9},
        {'id': 'x', 'category': 'pushups', 'target': 3},
        {'category': 'days', 'target': 1},
      ]);
      expect(goals.single.current, 3);
    });

    test('notification settings fall back on malformed times', () {
      final s = parseSettings({
        'quietHoursEnabled': true,
        'quietHoursStart': '25:99:00',
        'reminderTime': '19:30',
        'weeklySummaryDay': 9,
      });
      expect(s.quietStart, '22:00');
      expect(s.reminderTime, '19:30');
      expect(s.weeklySummaryDay, 6);
      expect(s.courseUpdates, isTrue);
    });

    test('ticket create posts multipart without an empty attachment', () async {
      final adapter = RecordingAdapter();
      final dio = createApiClient(
        config: AppConfig.parse(
          environment: 'production',
          apiBaseUrl: 'https://lms.example.test/api',
        ),
        tokenStore: MemoryTokenStore(),
        languageCode: () => 'en',
      )..httpClientAdapter = adapter;
      addTearDown(() => dio.close(force: true));
      adapter.body = {
        'data': {'id': 'SUP-1', 'subject': 'Help', 'status': 'open'},
      };
      final ticket = await ApiSupportRepository(dio).create(
        subject: ' Help me ',
        category: 'technical',
        urgent: true,
        message: 'Something is broken.',
      );
      expect(ticket.id, 'SUP-1');
      final form = adapter.request!.data as FormData;
      expect(Map.fromEntries(form.fields), {
        'subject': 'Help me',
        'category': 'technical',
        'priority': 'urgent',
        'message': 'Something is broken.',
      });
      expect(form.files, isEmpty);
    });
  });
}
