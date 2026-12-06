/// Which courses the student can study and which lessons they finished.
final class LearningOverview {
  const LearningOverview({
    this.enrolledIds = const {},
    this.completedLessons = const {},
    this.workspace = const {},
  });
  final Set<String> enrolledIds;

  /// `courseId.lessonSlug` → the student's note and bookmark.
  final Map<String, LessonNotes> workspace;

  LessonNotes notesFor(String courseId, String lessonId) =>
      workspace['$courseId.$lessonId'] ?? const LessonNotes();

  /// Course id → completed lesson slugs.
  final Map<String, Set<String>> completedLessons;

  Set<String> completedIn(String courseId) =>
      completedLessons[courseId] ?? const {};

  bool isCompleted(String courseId, String lessonId) =>
      completedIn(courseId).contains(lessonId);
}

final class LessonNotes {
  const LessonNotes({this.note = '', this.bookmarked = false});
  final String note;
  final bool bookmarked;
}

final class LearningSummary {
  const LearningSummary({
    this.currentStreak = 0,
    this.completedLessons = 0,
    this.studyMinutes = 0,
    this.weeklyMinutes = 0,
    this.passedAssessments = 0,
    this.certificateCount = 0,
    this.weeklyActivity = const [],
  });
  final int currentStreak;
  final int completedLessons;
  final int studyMinutes;
  final int weeklyMinutes;
  final int passedAssessments;
  final int certificateCount;

  /// Oldest → today, seven entries.
  final List<DayActivity> weeklyActivity;
}

final class DayActivity {
  const DayActivity(this.date, this.completedLessons);
  final DateTime date;
  final int completedLessons;
}

/// Server-validated progress signals; the server decides completion.
abstract interface class LearningRepository {
  Future<LearningOverview> overview();
  Future<LearningSummary> summary();

  /// Returns a milestone key such as `lessons_5` when the server awards one.
  Future<String?> complete(String courseId, String lessonId);

  Future<void> recordProgress(
    String courseId,
    String lessonId, {
    bool? contentOpened,
    bool? videoConfirmed,
    int? playbackSeconds,
    String? note,
    bool? bookmarked,
  });
}
