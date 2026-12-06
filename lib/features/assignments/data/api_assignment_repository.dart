import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/assignment.dart';

final class ApiAssignmentRepository implements AssignmentRepository {
  const ApiAssignmentRepository(this._dio);
  final Dio _dio;

  static String _path(AssignmentRef ref) =>
      'courses/${Uri.encodeComponent(ref.courseId)}/lessons/${Uri.encodeComponent(ref.lessonId)}/assignments/${ref.id}';

  @override
  Future<List<AssignmentHubItem>> hub() => apiCall(() async {
    // shortcut: reads up to 10 pages (120 items); add paging UI if needed.
    final items = <AssignmentHubItem>[];
    for (var page = 1; page <= 10; page++) {
      final response = await _dio.get<Object?>(
        'me/assignments',
        queryParameters: {'page': page},
      );
      final body = jsonMap(response.data);
      items.addAll(
        jsonMaps(
          body['data'],
        ).map(parseHubAssignment).whereType<AssignmentHubItem>(),
      );
      if (page >= jsonInt(jsonMap(body['meta'])['lastPage'], 1)) break;
    }
    return items;
  });

  @override
  Future<Assignment> show(AssignmentRef ref) => apiCall(() async {
    final response = await _dio.get<Object?>(_path(ref));
    return parseAssignment(ref, jsonMap(jsonMap(response.data)['data']));
  });

  @override
  Future<Assignment> submit(
    AssignmentRef ref, {
    String? body,
    UploadFile? file,
  }) => apiCall(() async {
    final form = FormData.fromMap({
      if (body != null && body.trim().isNotEmpty) 'body': body.trim(),
      if (file != null)
        'file': await MultipartFile.fromFile(file.path, filename: file.name),
    });
    final response = await _dio.post<Object?>(
      '${_path(ref)}/submissions',
      data: form,
    );
    return parseAssignment(ref, jsonMap(jsonMap(response.data)['data']));
  });
}

Assignment parseAssignment(AssignmentRef ref, Map<String, Object?> json) {
  final submission = jsonMap(json['submission']);
  return Assignment(
    ref: ref,
    title: jsonString(json['title']) ?? jsonString(json['titleEn']) ?? '',
    titleEn: jsonString(json['titleEn']),
    description: jsonString(json['description']),
    descriptionEn: jsonString(json['descriptionEn']),
    dueAt: jsonDate(json['dueDate'] ?? json['dueAt']),
    status: jsonString(json['status']) ?? 'ready',
    canSubmit: jsonBool(json['canSubmit']),
    submission:
        submission.isEmpty &&
            json['fileName'] == null &&
            json['submittedAt'] == null
        ? null
        : Submission(
            body: jsonString(submission['body']),
            fileName: jsonString(submission['fileName'] ?? json['fileName']),
            submittedAt: jsonDate(
              submission['submittedAt'] ?? json['submittedAt'],
            ),
            score: (submission['score'] ?? json['score']) == null
                ? null
                : jsonDouble(submission['score'] ?? json['score']),
            feedback: jsonString(submission['feedback'] ?? json['feedback']),
          ),
  );
}

AssignmentHubItem? parseHubAssignment(Map<String, Object?> json) {
  final id = jsonInt(json['id'], -1);
  final course = jsonMap(json['course']);
  final lesson = jsonMap(json['lesson']);
  final courseId = jsonString(course['id']);
  final lessonId = jsonString(lesson['id']);
  if (id < 0 || courseId == null || lessonId == null) return null;
  return AssignmentHubItem(
    assignment: parseAssignment(AssignmentRef(courseId, lessonId, id), json),
    courseTitle: jsonString(course['title']) ?? '',
    courseTitleEn: jsonString(course['titleEn']),
    lessonTitle: jsonString(lesson['title']),
    lessonTitleEn: jsonString(lesson['titleEn']),
    canOpen: jsonBool(json['canOpen']),
  );
}
