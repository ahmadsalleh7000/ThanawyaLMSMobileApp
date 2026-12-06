/// Addresses one assignment on the API (it lives under a lesson).
final class AssignmentRef {
  const AssignmentRef(this.courseId, this.lessonId, this.id);
  final String courseId;
  final String lessonId;
  final int id;

  @override
  bool operator ==(Object other) =>
      other is AssignmentRef &&
      other.courseId == courseId &&
      other.lessonId == lessonId &&
      other.id == id;

  @override
  int get hashCode => Object.hash(courseId, lessonId, id);
}

final class Submission {
  const Submission({
    this.body,
    this.fileName,
    this.submittedAt,
    this.score,
    this.feedback,
  });
  final String? body;
  final String? fileName;
  final DateTime? submittedAt;
  final double? score;
  final String? feedback;
}

/// ready, overdue, submitted, late, returned, resubmitted, graded.
final class Assignment {
  const Assignment({
    required this.ref,
    required this.title,
    this.titleEn,
    this.description,
    this.descriptionEn,
    this.dueAt,
    this.status = 'ready',
    this.canSubmit = true,
    this.submission,
  });
  final AssignmentRef ref;
  final String title;
  final String? titleEn;
  final String? description;
  final String? descriptionEn;
  final DateTime? dueAt;
  final String status;
  final bool canSubmit;
  final Submission? submission;
}

/// A row in the student's assignment list, with its course and lesson.
final class AssignmentHubItem {
  const AssignmentHubItem({
    required this.assignment,
    required this.courseTitle,
    this.courseTitleEn,
    this.lessonTitle,
    this.lessonTitleEn,
    this.canOpen = true,
  });
  final Assignment assignment;
  final String courseTitle;
  final String? courseTitleEn;
  final String? lessonTitle;
  final String? lessonTitleEn;
  final bool canOpen;
}

/// A file chosen on the device; Laravel checks type and size again.
final class UploadFile {
  const UploadFile({required this.path, required this.name});
  final String path;
  final String name;
}

abstract interface class AssignmentRepository {
  Future<List<AssignmentHubItem>> hub();
  Future<Assignment> show(AssignmentRef ref);
  Future<Assignment> submit(
    AssignmentRef ref, {
    String? body,
    UploadFile? file,
  });
}
