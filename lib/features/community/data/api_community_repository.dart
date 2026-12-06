import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/community.dart';

final class ApiCommunityRepository implements CommunityRepository {
  const ApiCommunityRepository(this._dio);
  final Dio _dio;

  static String _course(String id) => 'courses/${Uri.encodeComponent(id)}';

  static String _base(DiscussionTarget t) => t.isLesson
      ? '${_course(t.courseId)}/lessons/${Uri.encodeComponent(t.lessonId!)}/comments'
      : '${_course(t.courseId)}/discussion';

  static void _lessonOnly(DiscussionTarget t) {
    // The course board has no edit/delete/report endpoints.
    if (!t.isLesson) throw UnsupportedError('Lesson comments only.');
  }

  @override
  Future<CommentPage> comments(DiscussionTarget target, {int page = 1}) =>
      apiCall(() async {
        final response = await _dio.get<Object?>(
          _base(target),
          queryParameters: {'page': page},
        );
        final body = jsonMap(response.data);
        final meta = jsonMap(body['meta']);
        return CommentPage(
          comments: jsonMaps(
            body['data'],
          ).map(parseComment).whereType<Comment>().toList(),
          lastPage: jsonInt(meta['lastPage'], 1),
          total: jsonInt(meta['commentCount'] ?? meta['total']),
          enabled:
              meta['commentsEnabled'] == null ||
              jsonBool(meta['commentsEnabled']),
        );
      });

  @override
  Future<void> post(DiscussionTarget target, String content) => apiCall(
    () => _dio.post<Object?>(_base(target), data: {'content': content.trim()}),
  );

  @override
  Future<void> reply(DiscussionTarget target, int commentId, String content) =>
      apiCall(
        () => _dio.post<Object?>(
          '${_base(target)}/$commentId/replies',
          data: {'content': content.trim()},
        ),
      );

  @override
  Future<void> edit(DiscussionTarget target, int commentId, String content) {
    _lessonOnly(target);
    return apiCall(
      () => _dio.patch<Object?>(
        '${_base(target)}/$commentId',
        data: {'content': content.trim()},
      ),
    );
  }

  @override
  Future<void> delete(DiscussionTarget target, int commentId) {
    _lessonOnly(target);
    return apiCall(() => _dio.delete<Object?>('${_base(target)}/$commentId'));
  }

  @override
  Future<void> report(DiscussionTarget target, int commentId, String reason) {
    _lessonOnly(target);
    return apiCall(
      () => _dio.post<Object?>(
        '${_base(target)}/$commentId/reports',
        data: {'reason': reason},
      ),
    );
  }

  @override
  Future<ReviewPage> reviews(String courseId, {int page = 1}) =>
      apiCall(() async {
        final response = await _dio.get<Object?>(
          '${_course(courseId)}/reviews',
          queryParameters: {'page': page},
        );
        return parseReviewPage(jsonMap(response.data));
      });

  @override
  Future<void> saveReview(
    String courseId, {
    required int rating,
    required String comment,
  }) => apiCall(
    () => _dio.post<Object?>(
      '${_course(courseId)}/reviews',
      data: {'rating': rating, 'comment': comment.trim()},
    ),
  );

  @override
  Future<void> deleteReview(String courseId) =>
      apiCall(() => _dio.delete<Object?>('${_course(courseId)}/reviews'));
}

Comment? parseComment(Map<String, Object?> json) {
  final id = jsonInt(json['id'], -1);
  if (id < 0) return null;
  final author = jsonMap(json['author']);
  return Comment(
    id: id,
    content: jsonString(json['content']) ?? '',
    authorName: jsonString(author['name']) ?? '',
    authorRole: jsonString(author['role']) ?? 'student',
    createdAt: jsonDate(json['createdAt']),
    edited: jsonBool(json['edited']),
    canEdit: jsonBool(json['canEdit']),
    canDelete: jsonBool(json['canDelete']),
    canReply: json['canReply'] == null || jsonBool(json['canReply']),
    replies: jsonMaps(
      json['replies'],
    ).map(parseComment).whereType<Comment>().toList(),
  );
}

/// Laravel's paginator puts `last_page` at the top level; extras in `meta`.
ReviewPage parseReviewPage(Map<String, Object?> json) {
  final meta = jsonMap(json['meta']);
  final own = jsonMap(meta['ownReview']);
  return ReviewPage(
    reviews: [
      for (final r in jsonMaps(json['data']))
        Review(
          id: jsonInt(r['id']),
          name: jsonString(r['name']) ?? '',
          rating: jsonInt(r['rating']).clamp(1, 5),
          comment: jsonString(r['comment']) ?? '',
          date: jsonDate(r['date']),
        ),
    ],
    lastPage: jsonInt(json['last_page'] ?? meta['lastPage'], 1),
    average: jsonDouble(meta['averageRating']),
    count: jsonInt(meta['reviewCount']),
    canReview: jsonBool(meta['canReview']),
    own: own.isEmpty
        ? null
        : OwnReview(
            rating: jsonInt(own['rating'], 5).clamp(1, 5),
            comment: jsonString(own['comment']) ?? '',
            status: jsonString(own['status']) ?? 'pending',
            moderationNote: jsonString(own['moderationNote']),
          ),
  );
}
