import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/learning.dart';

final class ApiLearningRepository implements LearningRepository {
  ApiLearningRepository(this._dio);
  final Dio _dio;

  String _lessonPath(String courseId, String lessonId) =>
      'courses/${Uri.encodeComponent(courseId)}/lessons/${Uri.encodeComponent(lessonId)}';

  @override
  Future<LearningOverview> overview() async {
    final response = await apiCall(() => _dio.get<Object?>('me/learning'));
    return parseOverview(jsonMap(response.data));
  }

  @override
  Future<LearningSummary> summary() async {
    final response = await apiCall(
      () => _dio.get<Object?>('me/learning-summary'),
    );
    return parseSummary(jsonMap(jsonMap(response.data)['data']));
  }

  @override
  Future<String?> complete(String courseId, String lessonId) async {
    final response = await apiCall(
      () => _dio.post<Object?>('${_lessonPath(courseId, lessonId)}/complete'),
    );
    return jsonString(jsonMap(response.data)['celebration']);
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
  }) => apiCall(
    () => _dio.patch<Object?>(
      '${_lessonPath(courseId, lessonId)}/workspace',
      data: {
        'content_opened': ?contentOpened,
        'video_confirmed': ?videoConfirmed,
        // Server validation caps this at one day.
        if (playbackSeconds != null)
          'playback_seconds': playbackSeconds.clamp(0, 86400),
        'note': ?note,
        'is_bookmarked': ?bookmarked,
      },
    ),
  );
}

LearningOverview parseOverview(Map<String, Object?> json) => LearningOverview(
  enrolledIds: jsonStrings(json['enrolledIds']).toSet(),
  completedLessons: {
    for (final entry in jsonMap(json['completedLessons']).entries)
      entry.key: jsonStrings(entry.value).toSet(),
  },
  workspace: {
    for (final entry in jsonMap(json['lessonWorkspace']).entries)
      entry.key: LessonNotes(
        note: jsonString(jsonMap(entry.value)['note']) ?? '',
        bookmarked: jsonBool(jsonMap(entry.value)['isBookmarked']),
      ),
  },
);

LearningSummary parseSummary(Map<String, Object?> json) => LearningSummary(
  currentStreak: jsonInt(json['currentStreak']),
  completedLessons: jsonInt(json['completedLessons']),
  studyMinutes: jsonInt(json['studyMinutes']),
  weeklyMinutes: jsonInt(json['weeklyMinutes']),
  passedAssessments: jsonInt(json['passedAssessments']),
  certificateCount: jsonInt(json['certificateCount']),
  weeklyActivity: [
    for (final day in jsonMaps(json['weeklyActivity']))
      if (DateTime.tryParse(jsonString(day['date']) ?? '') case final date?)
        DayActivity(date, jsonInt(day['completedLessons'])),
  ],
);
