import 'dart:async';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tebyan_mobile/core/errors/app_failure.dart';
import 'package:tebyan_mobile/core/storage/token_store.dart';
import 'package:tebyan_mobile/features/assessments/domain/assessment.dart';
import 'package:tebyan_mobile/features/assignments/domain/assignment.dart';
import 'package:tebyan_mobile/features/auth/domain/account_deletion.dart';
import 'package:tebyan_mobile/features/community/domain/community.dart';
import 'package:tebyan_mobile/features/planning/domain/planning.dart';
import 'package:tebyan_mobile/features/support/domain/support.dart';
import 'package:tebyan_mobile/features/auth/domain/app_user.dart';
import 'package:tebyan_mobile/features/auth/domain/auth_repository.dart';
import 'package:tebyan_mobile/features/catalog/domain/catalog_repository.dart';
import 'package:tebyan_mobile/features/catalog/domain/course.dart';
import 'package:tebyan_mobile/features/certificates/domain/certificate.dart';
import 'package:tebyan_mobile/features/learning/domain/learning.dart';
import 'package:tebyan_mobile/features/notifications/domain/notifications.dart';
import 'package:tebyan_mobile/features/push/domain/push.dart';
import 'package:tebyan_mobile/features/settings/domain/app_preferences.dart';
import 'package:tebyan_mobile/features/settings/domain/preferences_repository.dart';
import 'package:tebyan_mobile/features/subscription/domain/subscription.dart';

class MemoryPreferencesRepository implements PreferencesRepository {
  AppPreferences value = const AppPreferences();
  bool failLoad = false;
  bool failSave = false;
  Completer<void>? saveGate;
  int writes = 0;

  @override
  Future<AppPreferences> load() async {
    if (failLoad) throw StateError('Preference storage unavailable');
    return value;
  }

  @override
  Future<void> save(AppPreferences preferences) async {
    writes++;
    await saveGate?.future;
    if (failSave) throw StateError('Preference write failed');
    value = preferences;
  }
}

class MemoryPreferenceStorage implements SharedPreferencesAsync {
  final values = <String, String>{};
  @override
  Future<String?> getString(String key) async => values[key];
  @override
  Future<void> setString(String key, String value) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MemoryTokenStore implements TokenStore {
  String? token;
  int reads = 0;
  @override
  Future<String?> read() async {
    reads++;
    return token;
  }

  @override
  Future<void> write(String token) async {
    this.token = token;
  }

  @override
  Future<void> clear() async {
    token = null;
  }
}

/// Signed-in student returned by [FakeAuthRepository] by default.
const student = AppUser(
  id: 1,
  name: 'Mona Adel',
  email: 'mona@example.com',
  role: UserRole.student,
);

class FakeAuthRepository implements AuthRepository {
  FakeAuthRepository({this.restored, this.loginResult = student});
  AppUser? restored;
  AppUser loginResult;
  Object? restoreError;
  Object? loginError;
  String? currentToken = 'token-1';
  int logouts = 0;

  @override
  Future<AppUser?> restore() async {
    if (restoreError case final error?) throw error;
    return restored;
  }

  @override
  Future<AppUser> login({
    required String identity,
    required String password,
  }) async {
    if (loginError case final error?) throw error;
    currentToken = 'token-2';
    return loginResult;
  }

  @override
  Future<void> logout() async {
    logouts++;
    currentToken = null;
  }

  @override
  Future<AppUser> setForcedPassword({
    required String password,
    required String confirmation,
  }) async => student;

  @override
  Future<void> requestPasswordReset(String email) async {}

  final calls = <String>[];
  AccountDeletion? deletion;
  Object? accountError;

  Future<void> _call(String name) async {
    calls.add(name);
    if (accountError case final error?) throw error;
  }

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String email,
  }) async {
    await _call('profile:$name:$email');
    return AppUser(id: 1, name: name, email: email, role: UserRole.student);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String password,
    required String confirmation,
  }) => _call('password:$current:$password');

  @override
  Future<void> resendVerification() => _call('verify');

  @override
  Future<AccountDeletion?> deletionStatus() async => deletion;

  @override
  Future<AccountDeletion> requestDeletion({
    required String password,
    String? reason,
  }) async {
    await _call('delete:$password');
    return deletion = AccountDeletion(
      status: 'pending',
      scheduledFor: DateTime(2027, 1, 4),
      canCancel: true,
    );
  }

  @override
  Future<AccountDeletion> cancelDeletion() async {
    await _call('cancel');
    return deletion = AccountDeletion(
      status: 'cancelled',
      scheduledFor: DateTime(2027, 1, 4),
      canCancel: false,
    );
  }

  @override
  Future<bool> discardIfCurrent(String token) async {
    if (token != currentToken) return false;
    currentToken = null;
    return true;
  }
}

const sampleLesson = Lesson(
  id: 'intro',
  title: 'مقدمة',
  titleEn: 'Introduction',
  durationMinutes: 12,
  videoUrl: 'https://www.youtube.com/watch?v=abc',
  rules: CompletionRules(minimumVideoSeconds: 60),
  sections: [
    LessonSection(
      type: 'introduction',
      title: 'Welcome',
      text: 'Python basics.',
    ),
    LessonSection(
      type: 'code',
      title: 'Example',
      code: 'print("hi")',
      expectedOutput: 'hi',
    ),
    LessonSection(type: 'important_note', title: 'Note', text: 'Case matters.'),
  ],
  documents: [LessonDocument(mediaId: 1, name: 'Lesson file.pdf')],
  transcript: ['نتعرف على بايثون.'],
  transcriptEn: ['We meet Python.'],
  assignments: [
    LessonAssignment(id: 4, title: 'اكتب برنامجًا', titleEn: 'Write a program'),
  ],
  practices: [
    LessonPractice(
      id: 9,
      title: 'تدريب المقدمة',
      titleEn: 'Intro practice',
      questionCount: 3,
    ),
  ],
);

const sampleCourse = Course(
  id: 'python-1',
  title: 'بايثون من البداية',
  titleEn: 'Python from the Beginning',
  summary: 'ابدأ بأساسيات البرمجة.',
  summaryEn: 'Programming foundations.',
  category: 'Programming',
  level: 'Beginner',
  isFree: true,
  instructor: 'أحمد',
  instructorEn: 'Ahmed',
  lessons: [
    sampleLesson,
    Lesson(
      id: 'variables',
      title: 'المتغيرات',
      titleEn: 'Variables',
      durationMinutes: 20,
      sections: [LessonSection(type: 'paragraph', text: 'x = 1')],
    ),
    Lesson(
      id: 'conditions',
      title: 'الشروط',
      titleEn: 'Conditions',
      locked: true,
    ),
  ],
);

const paidCourse = Course(
  id: 'web-1',
  title: 'تطوير الويب',
  titleEn: 'Web development',
  price: 200,
);

class FakeCatalogRepository implements CatalogRepository {
  List<Course> catalog = [sampleCourse, paidCourse];
  int enrollments = 0;

  @override
  Future<List<Course>> courses() async => catalog;

  @override
  Future<Course> course(String id) async =>
      catalog.firstWhere((course) => course.id == id);

  @override
  Future<void> enroll(String courseId) async => enrollments++;

  List<LearningPath> paths = const [
    LearningPath(
      id: 'grade-1',
      name: 'مسار الصف الأول',
      nameEn: 'Grade 1 Path',
      descriptionEn: 'Grade 1 courses ordered by semester and level.',
      durationMinutes: 32,
      courseIds: ['python-1', 'missing-course'],
    ),
  ];

  @override
  Future<List<LearningPath>> learningPaths() async => paths;

  @override
  Future<String> documentUrl(int mediaId) async =>
      'https://example.com/file.pdf';
}

class FakeLearningRepository implements LearningRepository {
  LearningOverview value = const LearningOverview(
    enrolledIds: {'python-1'},
    completedLessons: {},
  );
  final completed = <String>[];
  final progress = <String>[];

  @override
  Future<LearningOverview> overview() async => value;

  @override
  Future<LearningSummary> summary() async => LearningSummary(
    currentStreak: 3,
    completedLessons: completed.length,
    studyMinutes: 95,
    weeklyActivity: [
      for (var day = 6; day >= 0; day--)
        DayActivity(DateTime(2026, 12, 5 - day), day == 0 ? 2 : day % 2),
    ],
  );

  @override
  Future<String?> complete(String courseId, String lessonId) async {
    completed.add(lessonId);
    value = LearningOverview(
      enrolledIds: value.enrolledIds,
      completedLessons: {
        courseId: {...value.completedIn(courseId), lessonId},
      },
      workspace: value.workspace,
    );
    return completed.length == 1 ? 'lessons_1' : null;
  }

  @override
  Future<void> recordProgress(
    String courseId,
    String lessonId, {
    bool? contentOpened,
    bool? videoConfirmed,
    int? playbackSeconds,
    String? note,
    bool? bookmarked,
  }) async {
    progress.add(
      [
        lessonId,
        if (contentOpened == true) 'opened',
        if (videoConfirmed == true) 'video',
        if (note != null) 'note=$note',
        if (bookmarked != null) 'bookmark=$bookmarked',
      ].join(':'),
    );
    if (note != null || bookmarked != null) {
      final key = '$courseId.$lessonId';
      final old = value.notesFor(courseId, lessonId);
      value = LearningOverview(
        enrolledIds: value.enrolledIds,
        completedLessons: value.completedLessons,
        workspace: {
          ...value.workspace,
          key: LessonNotes(
            note: note ?? old.note,
            bookmarked: bookmarked ?? old.bookmarked,
          ),
        },
      );
    }
  }
}

class FakeNotificationRepository implements NotificationRepository {
  List<AppNotification> items = [
    AppNotification(
      id: 1,
      date: DateTime(2026, 12, 1),
      title: 'New lesson',
      titleAr: 'درس جديد',
    ),
    AppNotification(
      id: 2,
      date: DateTime(2026, 11, 30),
      title: 'Welcome',
      isRead: true,
    ),
  ];
  bool failMarkRead = false;
  int loads = 0;

  @override
  Future<NotificationPage> page(int page) async {
    loads++;
    return NotificationPage(
      items: items,
      page: 1,
      lastPage: 1,
      unreadCount: items.where((item) => !item.isRead).length,
    );
  }

  @override
  Future<void> markRead(int id) async {
    if (failMarkRead) throw AppFailure(kind: FailureKind.server);
  }

  @override
  Future<void> markAllRead() async {}
}

class FakeSubscriptionRepository implements SubscriptionRepository {
  SubscriptionStatus value = SubscriptionStatus(
    state: SubscriptionState.active,
    current: SubscriptionPeriod(
      planAr: 'الخطة الفصلية',
      planEn: 'Semester plan',
      gradeAr: 'الصف الأول الثانوي',
      gradeEn: 'Grade 10',
      startsAt: DateTime(2026, 9, 1),
      endsAt: DateTime.now().add(const Duration(days: 30, hours: 1)),
    ),
  );

  @override
  Future<SubscriptionStatus> status() async => value;
}

class FakePushMessaging implements PushMessaging {
  String? token = 'fcm-1';
  int disables = 0;
  // ignore: close_sinks
  final refreshes = StreamController<String>.broadcast();
  // ignore: close_sinks
  final foreground = StreamController<PushMessage>.broadcast();
  // ignore: close_sinks
  final opened = StreamController<void>.broadcast();

  @override
  Future<String?> enable() async => token;
  @override
  Future<void> disable() async => disables++;
  @override
  Stream<String> get tokenRefreshes => refreshes.stream;
  @override
  Stream<PushMessage> get foregroundMessages => foreground.stream;
  @override
  Stream<void> get openedMessages => opened.stream;
}

class FakePushRepository implements PushRepository {
  final registrations = <String>[];

  @override
  Future<void> register({
    required String token,
    required String platform,
    required String locale,
  }) async => registrations.add('$token:$platform:$locale');
}

class FakeCertificateRepository implements CertificateRepository {
  List<Certificate> items = [
    Certificate(
      id: 'CERT-7K2Q',
      courseId: 'python-1',
      course: 'بايثون من البداية',
      courseEn: 'Python from the Beginning',
      issuedAt: DateTime(2026, 11, 20),
      verificationUrl: 'https://tibyan.example/certificates/verify/CERT-7K2Q',
    ),
  ];

  @override
  Future<List<Certificate>> mine() async => items;
}

const examQuestions = [
  Question(
    id: 11,
    type: QuestionType.single,
    prompt: 'What does print do?',
    options: ['Shows output', 'Deletes files'],
  ),
  Question(
    id: 12,
    type: QuestionType.multiple,
    prompt: 'Which are Python types?',
    options: ['int', 'str', 'banana'],
  ),
  Question(id: 13, type: QuestionType.text, prompt: 'Keyword for functions?'),
];

/// Server rules that matter to the client: drafts persist answers, submit
/// is idempotent per draft and grades server-side.
class FakeAssessmentRepository implements AssessmentRepository {
  int? durationMinutes;
  int? secondsLeft;
  bool allowNavigation = true;
  bool requireAllAnswers = false;
  ExamPolicy policy = const ExamPolicy(attemptsRemaining: 2);
  bool reviewAllowed = true;
  bool failSaves = false;
  ExamDraft? draft;
  final saves = <Answers>[];
  final submits = <Answers>[];
  final started = <ExamRef>[];

  @override
  Future<List<HubItem>> hub() async => [
    HubItem(
      ref: const ExamRef.exam('python-1'),
      id: 5,
      title: 'بايثون من البداية',
      titleEn: 'Python from the Beginning',
      courseTitle: 'بايثون من البداية',
      courseTitleEn: 'Python from the Beginning',
      questionCount: 3,
      durationMinutes: durationMinutes,
      hasDraft: draft != null,
    ),
    const HubItem(
      ref: ExamRef.quiz('python-1', 'intro', 9),
      id: 9,
      title: 'تدريب المقدمة',
      titleEn: 'Intro practice',
      courseTitle: 'بايثون من البداية',
      courseTitleEn: 'Python from the Beginning',
      lessonTitle: 'مقدمة',
      lessonTitleEn: 'Introduction',
      questionCount: 3,
      result: 'passed',
      bestScore: 100,
    ),
  ];

  @override
  Future<ExamSession> load(ExamRef ref) async => ExamSession(
    ref: ref,
    id: ref.quizId ?? 5,
    titleEn: ref.kind == ExamKind.quiz ? 'Intro practice' : null,
    questions: examQuestions,
    passingScore: 70,
    durationMinutes: durationMinutes,
    allowNavigation: allowNavigation,
    requireAllAnswers: requireAllAnswers,
    policy: policy,
    draft: draft,
  );

  @override
  Future<ExamDraft> start(ExamRef ref) async {
    started.add(ref);
    return draft = ExamDraft(
      id: 77,
      answers: const {},
      currentIndex: 0,
      secondsLeft: secondsLeft,
    );
  }

  @override
  Future<ExamDraft> saveDraft(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
    required int currentIndex,
  }) async {
    if (failSaves) throw AppFailure(kind: FailureKind.network);
    saves.add(answers);
    return draft = ExamDraft(
      id: draftId,
      answers: answers,
      currentIndex: currentIndex,
      secondsLeft: secondsLeft,
    );
  }

  @override
  Future<ExamResult> submit(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
  }) async {
    submits.add(answers);
    draft = null;
    final correct = [
      answers[11] == 0,
      answers[12] is List && (answers[12]! as List).join() == '01',
      answers[13] == 'def',
    ];
    final score = correct.where((c) => c).length / 3 * 100;
    return ExamResult(
      attemptId: 1,
      score: score,
      correct: correct.where((c) => c).length,
      total: 3,
      passed: score >= 70,
      policy: policy,
      review: !reviewAllowed
          ? const []
          : [
              ReviewItem(
                questionId: 11,
                correct: correct[0],
                selected: answers[11],
                correctOption: 0,
              ),
              ReviewItem(
                questionId: 12,
                correct: correct[1],
                selected: answers[12],
                correctOptions: const [0, 1],
              ),
              ReviewItem(
                questionId: 13,
                correct: correct[2],
                selected: answers[13],
                correctAnswer: 'def',
                explanation: 'def starts a function.',
              ),
            ],
    );
  }
}

class FakeAssignmentRepository implements AssignmentRepository {
  static const ref = AssignmentRef('python-1', 'intro', 4);
  Assignment current = const Assignment(
    ref: ref,
    title: 'اكتب برنامجًا',
    titleEn: 'Write a program',
    descriptionEn: 'Print your name.',
    canSubmit: true,
  );
  final submissions = <(String?, UploadFile?)>[];

  @override
  Future<List<AssignmentHubItem>> hub() async => [
    AssignmentHubItem(
      assignment: current,
      courseTitle: 'بايثون من البداية',
      courseTitleEn: 'Python from the Beginning',
      lessonTitle: 'مقدمة',
      lessonTitleEn: 'Introduction',
    ),
  ];

  @override
  Future<Assignment> show(AssignmentRef ref) async => current;

  @override
  Future<Assignment> submit(
    AssignmentRef ref, {
    String? body,
    UploadFile? file,
  }) async {
    submissions.add((body, file));
    return current = Assignment(
      ref: ref,
      title: current.title,
      titleEn: current.titleEn,
      status: 'submitted',
      canSubmit: true,
      submission: Submission(
        body: body,
        submittedAt: DateTime.utc(2026, 12, 5),
      ),
    );
  }
}

class FakeCommunityRepository implements CommunityRepository {
  final posts = <DiscussionTarget, List<Comment>>{};
  final reports = <(int, String)>[];
  bool enabled = true;
  OwnReview? own;
  final savedReviews = <(int, String)>[];
  int _id = 100;

  List<Comment> _list(DiscussionTarget t) => posts.putIfAbsent(t, () => []);

  @override
  Future<CommentPage> comments(DiscussionTarget target, {int page = 1}) async =>
      CommentPage(comments: [..._list(target)], lastPage: 1, enabled: enabled);

  @override
  Future<void> post(DiscussionTarget target, String content) async =>
      _list(target).insert(
        0,
        Comment(
          id: _id++,
          content: content,
          authorName: 'Mona',
          canEdit: true,
          canDelete: true,
        ),
      );

  @override
  Future<void> reply(
    DiscussionTarget target,
    int commentId,
    String content,
  ) async {
    final list = _list(target);
    final i = list.indexWhere((c) => c.id == commentId);
    final c = list[i];
    list[i] = Comment(
      id: c.id,
      content: c.content,
      authorName: c.authorName,
      canEdit: c.canEdit,
      canDelete: c.canDelete,
      replies: [
        ...c.replies,
        Comment(id: _id++, content: content, authorName: 'Mona'),
      ],
    );
  }

  @override
  Future<void> edit(
    DiscussionTarget target,
    int commentId,
    String content,
  ) async {
    final list = _list(target);
    final i = list.indexWhere((c) => c.id == commentId);
    list[i] = Comment(
      id: commentId,
      content: content,
      authorName: list[i].authorName,
      edited: true,
      canEdit: true,
      canDelete: true,
    );
  }

  @override
  Future<void> delete(DiscussionTarget target, int commentId) async =>
      _list(target).removeWhere((c) => c.id == commentId);

  @override
  Future<void> report(
    DiscussionTarget target,
    int commentId,
    String reason,
  ) async => reports.add((commentId, reason));

  @override
  Future<ReviewPage> reviews(String courseId, {int page = 1}) async =>
      ReviewPage(
        reviews: const [
          Review(
            id: 1,
            name: 'Omar',
            rating: 4,
            comment: 'Clear and well paced.',
          ),
        ],
        lastPage: 1,
        average: 4,
        count: 1,
        canReview: true,
        own: own,
      );

  @override
  Future<void> saveReview(
    String courseId, {
    required int rating,
    required String comment,
  }) async {
    savedReviews.add((rating, comment));
    own = OwnReview(rating: rating, comment: comment);
  }

  @override
  Future<void> deleteReview(String courseId) async => own = null;
}

class FakePlanningRepository implements PlanningRepository {
  List<Goal> goals = const [
    Goal(
      id: 'g1',
      title: 'Finish Python',
      category: 'lessons',
      target: 3,
      current: 1,
    ),
  ];
  bool failSave = false;
  final saved = <List<Goal>>[];

  @override
  Future<Plan> plan() async => Plan(
    tasks: const [
      PlanTask(
        courseId: 'python-1',
        lessonId: 'variables',
        title: 'المتغيرات',
        titleEn: 'Variables',
        course: 'بايثون',
        courseEn: 'Python',
        durationMinutes: 20,
      ),
    ],
    weeklyTargetMinutes: 120,
    weeklyDoneMinutes: 45,
    events: [
      CalendarEvent(
        id: 'session-1',
        type: 'live_session',
        date: DateTime(2026, 12, 7, 18),
        title: 'مراجعة',
        titleEn: 'Live review',
        url: 'https://meet.example/abc',
      ),
      CalendarEvent(
        id: 'assignment-4',
        type: 'assignment',
        date: DateTime(2026, 12, 8, 12),
        title: 'اكتب برنامجًا',
        titleEn: 'Write a program',
      ),
    ],
    weakTopics: const [
      WeakTopic(
        courseId: 'python-1',
        topic: 'Loops',
        topicAr: 'الحلقات',
        score: 40,
        incorrect: 3,
      ),
    ],
    goals: goals,
  );

  @override
  Future<List<Goal>> saveGoals(List<Goal> next) async {
    if (failSave) throw AppFailure(kind: FailureKind.network);
    saved.add(next);
    return goals = next;
  }
}

class FakeSupportRepository
    implements SupportRepository, NotificationSettingsRepository {
  final tickets_ = <Ticket>[
    const Ticket(
      id: 'T-1',
      subject: 'Video does not load',
      category: 'technical',
    ),
    const Ticket(id: 'T-0', subject: 'Old question', status: 'closed'),
  ];
  final messages = <String, List<TicketMessage>>{
    'T-1': [
      const TicketMessage(
        id: 1,
        body: 'The lesson video spins forever.',
        author: 'Mona',
      ),
      const TicketMessage(
        id: 2,
        body: 'Which lesson is it?',
        author: 'Support',
        fromStaff: true,
      ),
    ],
    'T-0': [],
  };
  NotificationSettings settings = const NotificationSettings();
  bool failSettings = false;
  final savedSettings = <NotificationSettings>[];

  @override
  Future<List<Ticket>> tickets() async => [...tickets_];

  @override
  Future<(Ticket, List<TicketMessage>)> ticket(String id) async =>
      (tickets_.firstWhere((t) => t.id == id), [...messages[id]!]);

  @override
  Future<Ticket> create({
    required String subject,
    required String category,
    required bool urgent,
    required String message,
    TicketImage? image,
  }) async {
    final t = Ticket(
      id: 'T-${tickets_.length + 1}',
      subject: subject,
      category: category,
      priority: urgent ? 'urgent' : 'normal',
    );
    tickets_.insert(0, t);
    messages[t.id] = [TicketMessage(id: 9, body: message, author: 'Mona')];
    return t;
  }

  @override
  Future<void> reply(String id, String message, {TicketImage? image}) async =>
      messages[id]!.add(TicketMessage(id: 10, body: message, author: 'Mona'));

  @override
  Future<NotificationSettings> load() async => settings;

  @override
  Future<NotificationSettings> save(NotificationSettings next) async {
    if (failSettings) throw AppFailure(kind: FailureKind.network);
    savedSettings.add(next);
    return settings = next;
  }
}
