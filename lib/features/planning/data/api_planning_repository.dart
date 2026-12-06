import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/planning.dart';

final class ApiPlanningRepository implements PlanningRepository {
  const ApiPlanningRepository(this._dio);
  final Dio _dio;

  @override
  Future<Plan> plan() => apiCall(() async {
    // Four independent reads; run them together.
    final responses = await Future.wait([
      _dio.get<Object?>('student/planner'),
      _dio.get<Object?>('student/calendar'),
      _dio.get<Object?>('me/recommendations/weak-topics'),
      _dio.get<Object?>('me/learning-summary'),
    ]);
    final planner = jsonMap(jsonMap(responses[0].data)['data']);
    final weekly = jsonMap(planner['weeklyGoal']);
    final now = DateTime.now();
    return Plan(
      tasks: [
        for (final t in jsonMaps(planner['todayTasks']))
          if ((jsonString(t['courseId']), jsonString(t['id'])) case (
            final courseId?,
            final lessonId?,
          ))
            PlanTask(
              courseId: courseId,
              lessonId: lessonId,
              title: jsonString(t['title']) ?? jsonString(t['titleEn']) ?? '',
              titleEn: jsonString(t['titleEn']),
              course: jsonString(t['course']),
              courseEn: jsonString(t['courseEn']),
              durationMinutes: jsonInt(t['durationMinutes']),
            ),
      ],
      weeklyTargetMinutes: jsonInt(weekly['targetMinutes'], 120),
      weeklyDoneMinutes: jsonInt(weekly['completedMinutes']),
      events: parseEvents(jsonMap(responses[1].data)['data'], now: now),
      weakTopics: [
        for (final w in jsonMaps(jsonMap(responses[2].data)['data']))
          if (jsonString(w['courseId']) case final courseId?)
            WeakTopic(
              courseId: courseId,
              topic: jsonString(w['topic']) ?? '',
              topicAr: jsonString(w['topicAr']),
              course: jsonString(w['course']),
              courseEn: jsonString(w['courseEn']),
              score: jsonInt(w['score']),
              incorrect: jsonInt(w['incorrect']),
            ),
      ],
      goals: parseGoals(jsonMap(jsonMap(responses[3].data)['data'])['goals']),
    );
  });

  @override
  Future<List<Goal>> saveGoals(List<Goal> goals) => apiCall(() async {
    final response = await _dio.put<Object?>(
      'student/goals',
      data: {
        'goals': [
          for (final g in goals)
            {
              'id': g.id,
              'title': g.title,
              'category': g.category,
              'target': g.target,
              'current': g.current,
              'deadline': g.deadline,
            },
        ],
      },
    );
    return parseGoals(jsonMap(response.data)['data']);
  });
}

List<Goal> parseGoals(Object? value) => [
  for (final g in jsonMaps(value))
    if ((jsonString(g['id']), jsonString(g['category'])) case (
      final id?,
      final category?,
    ) when goalCategories.contains(category))
      Goal(
        id: id,
        title: jsonString(g['title']),
        category: category,
        target: jsonInt(g['target'], 1).clamp(1, 100),
        current: jsonInt(
          g['current'],
        ).clamp(0, jsonInt(g['target'], 1).clamp(1, 100)),
        deadline: jsonString(g['deadline']),
      ),
];

/// Upcoming items only, except recordings, which stay useful after the fact.
/// Only absolute http(s) links are kept: relative ones are website routes.
List<CalendarEvent> parseEvents(Object? value, {required DateTime now}) {
  final events = <CalendarEvent>[];
  for (final e in jsonMaps(value)) {
    final date = jsonDate(e['date']);
    final id = jsonString(e['id']);
    if (date == null || id == null) continue;
    final recording = jsonBool(e['isRecording']);
    if (!recording && date.isBefore(now.subtract(const Duration(hours: 3)))) {
      continue;
    }
    final url = jsonString(e['url']);
    final scheme = url == null ? null : Uri.tryParse(url)?.scheme;
    events.add(
      CalendarEvent(
        id: id,
        type: jsonString(e['type']) ?? 'announcement',
        date: date,
        title: jsonString(e['title']) ?? jsonString(e['titleEn']) ?? '',
        titleEn: jsonString(e['titleEn']),
        course: jsonString(e['course']),
        courseEn: jsonString(e['courseEn']),
        url: scheme == 'https' || scheme == 'http' ? url : null,
        isRecording: recording,
      ),
    );
  }
  return events..sort((a, b) => a.date.compareTo(b.date));
}
