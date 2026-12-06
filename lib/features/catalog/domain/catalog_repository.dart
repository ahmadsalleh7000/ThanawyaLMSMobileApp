import 'course.dart';

abstract interface class CatalogRepository {
  /// Lightweight list: lesson metadata only, no lesson bodies.
  Future<List<Course>> courses();

  /// Full course with the lesson content this user may access.
  Future<Course> course(String id);

  /// Free courses only; paid access is granted by subscription or payment.
  Future<void> enroll(String courseId);

  Future<List<LearningPath>> learningPaths();

  /// Short-lived signed URL for a lesson document.
  Future<String> documentUrl(int mediaId);
}
