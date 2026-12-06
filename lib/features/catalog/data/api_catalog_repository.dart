import 'package:dio/dio.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/catalog_repository.dart';
import '../domain/course.dart';

final class ApiCatalogRepository implements CatalogRepository {
  ApiCatalogRepository(this._dio);
  final Dio _dio;

  @override
  Future<List<Course>> courses() async {
    final response = await apiCall(
      () => _dio.get<Object?>('courses', queryParameters: {'view': 'catalog'}),
    );
    return jsonMaps(jsonMap(response.data)['data']).map(parseCourse).toList();
  }

  @override
  Future<Course> course(String id) async {
    final response = await apiCall(
      () => _dio.get<Object?>('courses/${Uri.encodeComponent(id)}'),
    );
    return parseCourse(jsonMap(jsonMap(response.data)['data']));
  }

  @override
  Future<void> enroll(String courseId) => apiCall(
    () => _dio.post<Object?>('courses/${Uri.encodeComponent(courseId)}/enroll'),
  );

  @override
  Future<List<LearningPath>> learningPaths() => apiCall(() async {
    final response = await _dio.get<Object?>('learning-paths');
    return jsonMaps(
      jsonMap(response.data)['data'],
    ).map(parseLearningPath).whereType<LearningPath>().toList();
  });

  @override
  Future<String> documentUrl(int mediaId) async {
    final response = await apiCall(
      () => _dio.get<Object?>('media/$mediaId/access'),
    );
    final url = jsonString(jsonMap(jsonMap(response.data)['data'])['url']);
    return url ?? (throw AppFailure(kind: FailureKind.unknown));
  }
}

Course parseCourse(Map<String, Object?> json) => Course(
  id: jsonString(json['id']) ?? (throw AppFailure(kind: FailureKind.unknown)),
  title: jsonString(json['title']) ?? '',
  titleEn: jsonString(json['titleEn']),
  summary: jsonString(json['summary']),
  summaryEn: jsonString(json['summaryEn']),
  description: jsonString(json['description']),
  descriptionEn: jsonString(json['descriptionEn']),
  imageUrl: jsonString(json['imageUrl']),
  category: jsonString(json['category']),
  grade: jsonString(json['grade']),
  level: jsonString(json['level']),
  isFree: jsonBool(json['isFree']),
  price: jsonDouble(json['price']),
  rating: jsonDouble(json['rating']),
  enrolledCount: jsonInt(json['enrolled']),
  instructor: jsonString(json['instructor']),
  instructorEn: jsonString(json['instructorEn']),
  lessons: jsonMaps(json['lessons']).map(parseLesson).toList(),
);

Lesson parseLesson(Map<String, Object?> json) {
  final rules = jsonMap(json['completionRules']);
  final state = jsonMap(json['learningState']);
  final pdf = jsonMap(json['contentPdf']);
  final pdfId = jsonBool(pdf['enabled']) ? jsonInt(pdf['mediaId'], -1) : -1;
  final documents = [
    for (final media in jsonMaps(json['media']))
      if (jsonString(media['mimeType']) == 'application/pdf')
        LessonDocument(
          mediaId: jsonInt(media['id']),
          name: jsonString(media['name']) ?? '',
          size: jsonInt(media['size']),
        ),
  ];
  // The main lesson PDF first, matching the web player.
  documents.sort(
    (a, b) => (b.mediaId == pdfId ? 1 : 0) - (a.mediaId == pdfId ? 1 : 0),
  );
  return Lesson(
    id: jsonString(json['id']) ?? (throw AppFailure(kind: FailureKind.unknown)),
    title: jsonString(json['title']) ?? '',
    titleEn: jsonString(json['titleEn']),
    durationMinutes: jsonInt(json['durationMinutes']),
    preview: jsonBool(json['preview']),
    locked: jsonBool(json['locked']),
    unitTitle: jsonString(json['unitTitle']),
    unitTitleEn: jsonString(json['unitTitleEn']),
    videoUrl: jsonString(json['videoUrl']),
    sections: jsonMaps(
      json['sections'],
    ).map(parseSection).whereType<LessonSection>().toList(),
    documents: documents,
    rules: CompletionRules(
      requireContentOpened: jsonBool(rules['require_content_opened']),
      requirePracticePassed: jsonBool(rules['require_practice_passed']),
      minimumVideoSeconds: jsonInt(rules['minimum_video_seconds']),
    ),
    state: LearningState(
      contentOpened: jsonBool(state['contentOpened']),
      videoConfirmed: jsonBool(state['videoConfirmed']),
      practicePassed: jsonBool(state['practicePassed']),
      playbackSeconds: jsonInt(state['playbackSeconds']),
    ),
    transcript: jsonStrings(json['transcript']),
    transcriptEn: jsonStrings(json['transcriptEn']),
    captions: [
      for (final cue in jsonMaps(json['captions']))
        if ((
              parseCueTime(jsonString(cue['start'])),
              parseCueTime(jsonString(cue['end'])),
              jsonString(cue['text']),
            )
            case (final start?, final end?, final text?) when end > start)
          CaptionCue(start, end, text),
    ],
    practices: [
      for (final t in jsonMaps(json['trainings']))
        if (jsonInt(t['id'], -1) case final id when id >= 0)
          LessonPractice(
            id: id,
            title: jsonString(t['title']) ?? jsonString(t['titleEn']) ?? '',
            titleEn: jsonString(t['titleEn']),
            questionCount: jsonInt(t['questionsCount']),
            passed: jsonBool(jsonMap(t['bestAttempt'])['passed']),
            bestScore: jsonMap(t['bestAttempt'])['score'] == null
                ? null
                : jsonDouble(jsonMap(t['bestAttempt'])['score']),
          ),
    ],
    assignments: [
      for (final a in jsonMaps(json['assignments']))
        if (jsonInt(a['id'], -1) case final id when id >= 0)
          LessonAssignment(
            id: id,
            title: jsonString(a['title']) ?? jsonString(a['titleEn']) ?? '',
            titleEn: jsonString(a['titleEn']),
            status: jsonString(a['status']) ?? 'ready',
          ),
    ],
  );
}

/// Null for blocks the app does not render (page breaks, web-hidden blocks).
LessonSection? parseSection(Map<String, Object?> json) {
  final type = jsonString(json['type']) ?? 'paragraph';
  if (type == 'page_break') return null;
  final content = jsonMap(json['content']);
  final worked = jsonMap(content['worked_example']);
  final mistake = jsonMap(content['common_mistake']);
  final code = jsonMap(content['code_example']);
  final image = jsonMap(content['image']);
  final question = jsonMap(content['question']);
  List<(SectionField, String)> labeled(
    Map<String, Object?> source,
    Map<String, SectionField> keys,
  ) => [
    for (final entry in keys.entries)
      if (jsonString(source[entry.key]) case final value?) (entry.value, value),
  ];
  return LessonSection(
    type: type,
    title: jsonString(json['title']),
    text: jsonString(content['text']),
    items: jsonStrings(content['items']),
    fields: [
      if (type == 'worked_example')
        ...labeled(worked, const {
          'problem': SectionField.problem,
          'thinking': SectionField.thinking,
          'solution': SectionField.solution,
          'explanation': SectionField.explanation,
          'key_lesson': SectionField.keyLesson,
        }),
      if (type == 'common_mistake')
        ...labeled(mistake, const {
          'mistake': SectionField.mistake,
          'correction': SectionField.correction,
        }),
      if (type == 'code')
        ...labeled(code, const {
          'problem': SectionField.problem,
          'logic': SectionField.logic,
          'explanation': SectionField.explanation,
          'try_it': SectionField.tryIt,
        }),
    ],
    code: type == 'code' ? jsonString(code['code']) : null,
    expectedOutput: type == 'code' ? jsonString(code['expected_output']) : null,
    formula: jsonString(content['formula']),
    tableRows: [
      for (final row in jsonList(jsonMap(content['table'])['rows']))
        jsonList(row).map((cell) => jsonString(cell) ?? '').toList(),
    ],
    imageUrl: type == 'image' ? jsonString(image['url']) : null,
    imageAlt: jsonString(image['alt']) ?? jsonString(image['caption']),
    question: type == 'question' && question.isNotEmpty
        ? SectionQuestion(
            prompt: jsonString(question['prompt']),
            options: jsonStrings(question['options']),
            answer: jsonString(question['answer']),
            explanation: jsonString(question['explanation']),
          )
        : null,
  );
}

/// Admin-entered cue times: `SS`, `MM:SS` or `HH:MM:SS`, optional `.mmm`
/// (a WebVTT/SRT comma also works). Null when unreadable.
Duration? parseCueTime(String? value) {
  final match = RegExp(
    r'^(?:(\d+):)?(?:(\d+):)?(\d+)(?:[.,](\d{1,3}))?$',
  ).firstMatch(value?.trim() ?? '');
  if (match == null) return null;
  final parts = [
    match[1],
    match[2],
  ].whereType<String>().map(int.parse).toList();
  final hours = parts.length == 2 ? parts[0] : 0;
  final minutes = parts.isEmpty ? 0 : parts.last;
  final millis = int.parse((match[4] ?? '0').padRight(3, '0'));
  return Duration(
    hours: hours,
    minutes: minutes,
    seconds: int.parse(match[3]!),
    milliseconds: millis,
  );
}

LearningPath? parseLearningPath(Map<String, Object?> json) {
  final id = jsonString(json['id']);
  if (id == null) return null;
  final courses = jsonMaps(json['courses'])
    ..sort((a, b) => jsonInt(a['position']).compareTo(jsonInt(b['position'])));
  return LearningPath(
    id: id,
    name: jsonString(json['name']) ?? id,
    nameEn: jsonString(json['nameEn']),
    description: jsonString(json['description']),
    descriptionEn: jsonString(json['descriptionEn']),
    durationMinutes: jsonInt(json['durationMinutes']),
    courseIds: courses
        .map((c) => jsonString(c['id']))
        .whereType<String>()
        .toList(),
  );
}
