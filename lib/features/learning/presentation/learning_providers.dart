import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../../catalog/domain/course.dart';
import '../../catalog/presentation/catalog_providers.dart';
import '../domain/learning.dart';

final learningRepositoryProvider = Provider<LearningRepository>(
  (ref) =>
      throw StateError('LearningRepository must be supplied by bootstrap.'),
);

final learningOverviewProvider = FutureProvider<LearningOverview>((ref) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(learningRepositoryProvider).overview();
});

final learningSummaryProvider = FutureProvider.autoDispose<LearningSummary>((
  ref,
) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(learningRepositoryProvider).summary();
});

/// An enrolled course with the student's progress through it.
final class CourseProgress {
  const CourseProgress(this.course, this.completed);
  final Course course;
  final Set<String> completed;

  int get total => course.lessons.length;
  double get fraction => total == 0 ? 0 : completed.length / total;
  bool get finished => total > 0 && completed.length >= total;

  /// First unfinished lesson the student may open.
  Lesson? get nextLesson => course.lessons
      .where((lesson) => !lesson.locked && !completed.contains(lesson.id))
      .firstOrNull;
}

final myCoursesProvider = FutureProvider<List<CourseProgress>>((ref) async {
  final (courses, overview) = await (
    ref.watch(catalogProvider.future),
    ref.watch(learningOverviewProvider.future),
  ).wait;
  return [
    for (final course in courses)
      if (overview.enrolledIds.contains(course.id))
        CourseProgress(course, overview.completedIn(course.id)),
  ];
});

/// Bookmarked lessons, resolved against the catalog's lesson metadata.
final savedLessonsProvider = Provider<List<(Course, Lesson)>>((ref) {
  final overview = ref.watch(learningOverviewProvider).value;
  final courses = ref.watch(catalogProvider).value;
  if (overview == null || courses == null) return const [];
  return [
    for (final course in courses)
      for (final lesson in course.lessons)
        if (overview.notesFor(course.id, lesson.id).bookmarked)
          (course, lesson),
  ];
});

/// Re-reads everything progress-related after a server-side change.
void refreshLearning(WidgetRef ref, {String? courseId}) {
  ref.invalidate(learningOverviewProvider);
  ref.invalidate(learningSummaryProvider);
  if (courseId != null) ref.invalidate(courseProvider(courseId));
}
