/// Today's next lesson in one course.
final class PlanTask {
  const PlanTask({
    required this.courseId,
    required this.lessonId,
    required this.title,
    this.titleEn,
    this.course,
    this.courseEn,
    this.durationMinutes = 0,
  });
  final String courseId;
  final String lessonId;
  final String title;
  final String? titleEn;
  final String? course;
  final String? courseEn;
  final int durationMinutes;
}

/// lesson (unlocks), assignment, assessment, live_session, announcement.
final class CalendarEvent {
  const CalendarEvent({
    required this.id,
    required this.type,
    required this.date,
    required this.title,
    this.titleEn,
    this.course,
    this.courseEn,
    this.url,
    this.isRecording = false,
  });
  final String id;
  final String type;
  final DateTime date;
  final String title;
  final String? titleEn;
  final String? course;
  final String? courseEn;

  /// Meeting or recording link for live sessions (absolute, opened outside).
  final String? url;
  final bool isRecording;
}

final class WeakTopic {
  const WeakTopic({
    required this.courseId,
    required this.topic,
    this.topicAr,
    this.course,
    this.courseEn,
    this.score = 0,
    this.incorrect = 0,
  });
  final String courseId;
  final String topic;
  final String? topicAr;
  final String? course;
  final String? courseEn;
  final int score;
  final int incorrect;
}

/// A personal goal the student tracks by hand (server limits mirrored).
final class Goal {
  const Goal({
    required this.id,
    required this.category,
    required this.target,
    this.title,
    this.current = 0,
    this.deadline,
  });
  final String id;
  final String? title;

  /// courses, lessons, hours or days.
  final String category;
  final int target;
  final int current;

  /// yyyy-MM-dd.
  final String? deadline;

  Goal copyWith({int? current}) => Goal(
    id: id,
    title: title,
    category: category,
    target: target,
    current: (current ?? this.current).clamp(0, target),
    deadline: deadline,
  );
}

const goalCategories = ['lessons', 'courses', 'hours', 'days'];
const maxGoals = 20;

final class Plan {
  const Plan({
    this.tasks = const [],
    this.weeklyTargetMinutes = 120,
    this.weeklyDoneMinutes = 0,
    this.events = const [],
    this.weakTopics = const [],
    this.goals = const [],
  });
  final List<PlanTask> tasks;
  final int weeklyTargetMinutes;
  final int weeklyDoneMinutes;
  final List<CalendarEvent> events;
  final List<WeakTopic> weakTopics;
  final List<Goal> goals;
}

abstract interface class PlanningRepository {
  Future<Plan> plan();

  /// Replaces the whole goal list, as the API does.
  Future<List<Goal>> saveGoals(List<Goal> goals);
}
