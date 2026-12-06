import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/community.dart';

final communityRepositoryProvider = Provider<CommunityRepository>(
  (ref) =>
      throw StateError('CommunityRepository must be supplied by bootstrap.'),
);

final class Discussion {
  const Discussion({
    required this.comments,
    required this.page,
    required this.lastPage,
    this.total = 0,
    this.enabled = true,
    this.loadingMore = false,
  });
  final List<Comment> comments;
  final int page;
  final int lastPage;
  final int total;
  final bool enabled;
  final bool loadingMore;
  bool get hasMore => page < lastPage;
}

final discussionProvider = AsyncNotifierProvider.autoDispose
    .family<DiscussionController, Discussion, DiscussionTarget>(
      DiscussionController.new,
    );

/// Mutations reload page one: new posts appear at the top (newest first).
final class DiscussionController extends AsyncNotifier<Discussion> {
  DiscussionController(this.target);
  final DiscussionTarget target;

  CommunityRepository get _repository => ref.read(communityRepositoryProvider);

  @override
  Future<Discussion> build() async {
    ref.watch(sessionUserIdProvider);
    final page = await ref.watch(communityRepositoryProvider).comments(target);
    return Discussion(
      comments: page.comments,
      page: 1,
      lastPage: page.lastPage,
      total: page.total,
      enabled: page.enabled,
    );
  }

  Future<void> loadMore() async {
    final current = state.value;
    if (current == null || current.loadingMore || !current.hasMore) return;
    state = AsyncData(_copy(current, loadingMore: true));
    try {
      final next = await _repository.comments(target, page: current.page + 1);
      final seen = current.comments.map((c) => c.id).toSet();
      state = AsyncData(
        Discussion(
          // Skip duplicates: new posts shift items between pages.
          comments: [
            ...current.comments,
            ...next.comments.where((c) => !seen.contains(c.id)),
          ],
          page: current.page + 1,
          lastPage: next.lastPage,
          total: next.total,
          enabled: next.enabled,
        ),
      );
    } catch (_) {
      state = AsyncData(_copy(current, loadingMore: false));
      rethrow;
    }
  }

  Future<void> _mutate(Future<void> Function() action) async {
    await action();
    ref.invalidateSelf();
    await future;
  }

  Future<void> post(String content) =>
      _mutate(() => _repository.post(target, content));
  Future<void> reply(int id, String content) =>
      _mutate(() => _repository.reply(target, id, content));
  Future<void> edit(int id, String content) =>
      _mutate(() => _repository.edit(target, id, content));
  Future<void> delete(int id) => _mutate(() => _repository.delete(target, id));
  Future<void> report(int id, String reason) =>
      _repository.report(target, id, reason);

  static Discussion _copy(Discussion d, {required bool loadingMore}) =>
      Discussion(
        comments: d.comments,
        page: d.page,
        lastPage: d.lastPage,
        total: d.total,
        enabled: d.enabled,
        loadingMore: loadingMore,
      );
}

/// First page of reviews plus the summary; the screen pages further itself.
final reviewsProvider = FutureProvider.autoDispose.family<ReviewPage, String>((
  ref,
  courseId,
) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(communityRepositoryProvider).reviews(courseId);
});
