/// Where a discussion lives: a lesson's Q&A or the course-wide board.
final class DiscussionTarget {
  const DiscussionTarget.course(this.courseId) : lessonId = null;
  const DiscussionTarget.lesson(this.courseId, String this.lessonId);
  final String courseId;
  final String? lessonId;

  /// The API only edits, deletes and reports lesson comments.
  bool get isLesson => lessonId != null;

  @override
  bool operator ==(Object other) =>
      other is DiscussionTarget &&
      other.courseId == courseId &&
      other.lessonId == lessonId;

  @override
  int get hashCode => Object.hash(courseId, lessonId);
}

final class Comment {
  const Comment({
    required this.id,
    required this.content,
    required this.authorName,
    this.authorRole = 'student',
    this.createdAt,
    this.edited = false,
    this.canEdit = false,
    this.canDelete = false,
    this.canReply = true,
    this.replies = const [],
  });
  final int id;
  final String content;
  final String authorName;

  /// student, teacher or admin.
  final String authorRole;
  final DateTime? createdAt;
  final bool edited;
  final bool canEdit;
  final bool canDelete;
  final bool canReply;
  final List<Comment> replies;
}

final class CommentPage {
  const CommentPage({
    required this.comments,
    required this.lastPage,
    this.total = 0,
    this.enabled = true,
  });
  final List<Comment> comments;
  final int lastPage;
  final int total;
  final bool enabled;
}

final class Review {
  const Review({
    required this.id,
    required this.name,
    required this.rating,
    required this.comment,
    this.date,
  });
  final int id;
  final String name;
  final int rating;
  final String comment;
  final DateTime? date;
}

/// The student's own review; status is pending, approved or rejected.
final class OwnReview {
  const OwnReview({
    required this.rating,
    required this.comment,
    this.status = 'pending',
    this.moderationNote,
  });
  final int rating;
  final String comment;
  final String status;
  final String? moderationNote;
}

final class ReviewPage {
  const ReviewPage({
    required this.reviews,
    required this.lastPage,
    this.average = 0,
    this.count = 0,
    this.canReview = false,
    this.own,
  });
  final List<Review> reviews;
  final int lastPage;
  final double average;
  final int count;
  final bool canReview;
  final OwnReview? own;
}

/// Reasons the server accepts for reporting a comment.
const reportReasons = [
  'harassment',
  'inappropriate',
  'spam',
  'privacy',
  'other',
];

abstract interface class CommunityRepository {
  Future<CommentPage> comments(DiscussionTarget target, {int page = 1});
  Future<void> post(DiscussionTarget target, String content);
  Future<void> reply(DiscussionTarget target, int commentId, String content);
  Future<void> edit(DiscussionTarget target, int commentId, String content);
  Future<void> delete(DiscussionTarget target, int commentId);
  Future<void> report(DiscussionTarget target, int commentId, String reason);

  Future<ReviewPage> reviews(String courseId, {int page = 1});
  Future<void> saveReview(
    String courseId, {
    required int rating,
    required String comment,
  });
  Future<void> deleteReview(String courseId);
}
