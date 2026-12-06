import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/assessment.dart';

final class ApiAssessmentRepository implements AssessmentRepository {
  const ApiAssessmentRepository(this._dio);
  final Dio _dio;

  static String _base(ExamRef ref) {
    final course = 'courses/${Uri.encodeComponent(ref.courseId)}';
    return ref.kind == ExamKind.exam
        ? '$course/assessment'
        : '$course/lessons/${Uri.encodeComponent(ref.lessonId!)}/practice/${ref.quizId}';
  }

  @override
  Future<List<HubItem>> hub() => apiCall(() async {
    // shortcut: reads up to 10 pages (120 items) in one go; add paging UI if
    // a student ever has more assessments than that.
    final items = <HubItem>[];
    for (var page = 1; page <= 10; page++) {
      final response = await _dio.get<Object?>(
        'me/assessments',
        queryParameters: {'page': page},
      );
      final body = jsonMap(response.data);
      items.addAll(
        jsonMaps(body['data']).map(parseHubItem).whereType<HubItem>(),
      );
      if (page >= jsonInt(jsonMap(body['meta'])['lastPage'], 1)) break;
    }
    return items;
  });

  @override
  Future<ExamSession> load(ExamRef ref) => apiCall(() async {
    final response = await _dio.get<Object?>(_base(ref));
    final body = jsonMap(response.data);
    // Quizzes wrap the payload in `data`; the course exam does not.
    return parseSession(
      ref,
      ref.kind == ExamKind.quiz ? jsonMap(body['data']) : body,
    );
  });

  @override
  Future<ExamDraft> start(ExamRef ref) => apiCall(() async {
    final response = await _dio.post<Object?>('${_base(ref)}/start');
    return parseDraft(jsonMap(response.data)['data'])!;
  });

  @override
  Future<ExamDraft> saveDraft(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
    required int currentIndex,
  }) => apiCall(() async {
    final response = await _dio.put<Object?>(
      '${_base(ref)}/draft',
      data: {
        'draft_id': draftId,
        'current_index': currentIndex,
        'answers': encodeAnswers(answers),
      },
    );
    return parseDraft(jsonMap(response.data)['data'])!;
  });

  @override
  Future<ExamResult> submit(
    ExamRef ref, {
    required int draftId,
    required Answers answers,
  }) => apiCall(() async {
    final response = await _dio.post<Object?>(
      ref.kind == ExamKind.exam ? '${_base(ref)}/submit' : _base(ref),
      data: {'draft_id': draftId, 'answers': encodeAnswers(answers)},
    );
    final body = jsonMap(response.data);
    return parseResult(
      ref.kind == ExamKind.exam
          ? body
          : jsonMap(jsonMap(body['data'])['result']),
    );
  });
}

/// JSON object keys must be strings; an empty map must still be an object.
Map<String, Object> encodeAnswers(Answers answers) => {
  for (final entry in answers.entries) '${entry.key}': entry.value,
};

Answers decodeAnswers(Object? value) => {
  for (final entry in jsonMap(value).entries)
    if (int.tryParse(entry.key) case final id?)
      if (switch (entry.value) {
            final int v => v,
            final String v => v,
            final List<Object?> v => (v.whereType<int>().toList()..sort()),
            _ => null,
          }
          case final answer?)
        id: answer,
};

ExamDraft? parseDraft(Object? value) {
  final json = jsonMap(value);
  final id = jsonInt(json['id'], -1);
  if (id < 0) return null;
  return ExamDraft(
    id: id,
    answers: decodeAnswers(json['answers']),
    currentIndex: jsonInt(json['currentIndex']),
    secondsLeft: json['secondsLeft'] == null
        ? null
        : jsonInt(json['secondsLeft']),
  );
}

ExamPolicy parsePolicy(Object? value) {
  final json = jsonMap(value);
  return ExamPolicy(
    canAttempt: json['canAttempt'] == null || jsonBool(json['canAttempt']),
    blockedReason: jsonString(json['blockedReason']),
    attemptsRemaining: json['attemptsRemaining'] == null
        ? null
        : jsonInt(json['attemptsRemaining']),
    retryAvailableAt: jsonDate(json['retryAvailableAt']),
  );
}

Question? parseQuestion(Map<String, Object?> json) {
  final id = jsonInt(json['id'], -1);
  final options = jsonStrings(json['options']);
  final type = switch (jsonString(json['type'])) {
    'multiple_select' => QuestionType.multiple,
    'short_answer' || 'fill_in_blank' => QuestionType.text,
    _ => QuestionType.single,
  };
  // An option question without options can't be answered: skip it safely.
  if (id < 0 || (type != QuestionType.text && options.isEmpty)) return null;
  return Question(
    id: id,
    type: type,
    prompt: jsonString(json['prompt']) ?? jsonString(json['promptAr']) ?? '',
    promptAr: jsonString(json['promptAr']),
    options: options,
    optionsAr: jsonStrings(json['optionsAr']),
  );
}

List<AttemptSummary> _attempts(Object? value) => [
  for (final a in jsonMaps(value))
    AttemptSummary(
      id: jsonInt(a['id']),
      score: jsonDouble(a['score']),
      passed: jsonBool(a['passed']),
      submittedAt: jsonDate(a['submittedAt']),
    ),
];

ExamSession parseSession(ExamRef ref, Map<String, Object?> json) => ExamSession(
  ref: ref,
  id: jsonInt(json['id']),
  title: jsonString(json['title']),
  titleEn: jsonString(json['titleEn']),
  instructions: jsonString(json['instructions']),
  instructionsEn: jsonString(json['instructionsEn']),
  questions: jsonMaps(
    json['questions'],
  ).map(parseQuestion).whereType<Question>().toList(),
  passingScore: jsonInt(json['passingScore'], 70),
  durationMinutes: json['duration'] == null ? null : jsonInt(json['duration']),
  allowNavigation:
      json['allowQuestionNavigation'] == null ||
      jsonBool(json['allowQuestionNavigation']),
  requireAllAnswers: jsonBool(json['requireAllAnswers']),
  policy: parsePolicy(json['policy']),
  draft: parseDraft(json['draft']),
  attempts: _attempts(json['attempts']),
);

ExamResult parseResult(Map<String, Object?> json) => ExamResult(
  attemptId: jsonInt(json['attemptId']),
  score: jsonDouble(json['score']),
  correct: jsonInt(json['correct']),
  total: jsonInt(json['total']),
  passed: jsonBool(json['passed']),
  certificateId: jsonString(json['certificateId']),
  policy: parsePolicy(json['policy']),
  review: [
    for (final item in jsonMaps(json['review']))
      ReviewItem(
        questionId: jsonInt(item['questionId']),
        correct: jsonBool(item['correct']),
        selected: item['selected'],
        correctOption: item['correctOption'] == null
            ? null
            : jsonInt(item['correctOption']),
        correctOptions: jsonList(
          item['correctOptions'],
        ).map((v) => jsonInt(v)).toList(),
        correctAnswer: jsonString(item['correctAnswer']),
        explanation: jsonString(item['explanation']),
        explanationAr: jsonString(item['explanationAr']),
      ),
  ],
);

HubItem? parseHubItem(Map<String, Object?> json) {
  final id = jsonInt(json['id'], -1);
  final course = jsonMap(json['course']);
  final lesson = jsonMap(json['lesson']);
  final courseId = jsonString(course['id']);
  if (id < 0 || courseId == null) return null;
  final isExam = jsonString(json['type']) == 'exam';
  final lessonId = jsonString(lesson['id']);
  if (!isExam && lessonId == null) return null;
  return HubItem(
    ref: isExam
        ? ExamRef.exam(courseId)
        : ExamRef.quiz(courseId, lessonId!, id),
    id: id,
    title: jsonString(json['title']) ?? jsonString(json['titleEn']) ?? '',
    titleEn: jsonString(json['titleEn']),
    courseTitle: jsonString(course['title']) ?? '',
    courseTitleEn: jsonString(course['titleEn']),
    lessonTitle: jsonString(lesson['title']),
    lessonTitleEn: jsonString(lesson['titleEn']),
    questionCount: jsonInt(json['questionCount']),
    durationMinutes: json['durationMinutes'] == null
        ? null
        : jsonInt(json['durationMinutes']),
    passingScore: jsonInt(json['passingScore'], 70),
    bestScore: json['bestScore'] == null ? null : jsonDouble(json['bestScore']),
    attemptsCount: jsonInt(json['attemptsCount']),
    result: jsonString(json['result']) ?? 'not_started',
    dueAt: jsonDate(json['dueAt']),
    canStart: jsonBool(json['canStart']),
    blockedReason: jsonString(json['blockedReason']),
    hasDraft: jsonBool(json['hasDraft']),
  );
}
