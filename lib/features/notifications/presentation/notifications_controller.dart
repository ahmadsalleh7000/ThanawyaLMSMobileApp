import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/notifications.dart';

final notificationRepositoryProvider = Provider<NotificationRepository>(
  (ref) =>
      throw StateError('NotificationRepository must be supplied by bootstrap.'),
);

final class NotificationFeed {
  const NotificationFeed({
    required this.items,
    required this.page,
    required this.lastPage,
    required this.unreadCount,
    this.loadingMore = false,
  });
  final List<AppNotification> items;
  final int page;
  final int lastPage;
  final int unreadCount;
  final bool loadingMore;

  bool get hasMore => page < lastPage;

  NotificationFeed copyWith({
    List<AppNotification>? items,
    int? page,
    int? lastPage,
    int? unreadCount,
    bool? loadingMore,
  }) => NotificationFeed(
    items: items ?? this.items,
    page: page ?? this.page,
    lastPage: lastPage ?? this.lastPage,
    unreadCount: unreadCount ?? this.unreadCount,
    loadingMore: loadingMore ?? this.loadingMore,
  );
}

final notificationsProvider =
    AsyncNotifierProvider<NotificationsController, NotificationFeed>(
      NotificationsController.new,
    );

/// Badge count for navigation; 0 while loading or failed.
final unreadCountProvider = Provider<int>(
  (ref) => ref.watch(
    notificationsProvider.select((feed) => feed.value?.unreadCount ?? 0),
  ),
);

final class NotificationsController extends AsyncNotifier<NotificationFeed> {
  NotificationRepository get _repository =>
      ref.read(notificationRepositoryProvider);

  @override
  Future<NotificationFeed> build() async {
    ref.watch(sessionUserIdProvider);
    final first = await ref.watch(notificationRepositoryProvider).page(1);
    return NotificationFeed(
      items: first.items,
      page: first.page,
      lastPage: first.lastPage,
      unreadCount: first.unreadCount,
    );
  }

  Future<void> loadMore() async {
    final feed = state.value;
    if (feed == null || feed.loadingMore || !feed.hasMore) return;
    state = AsyncData(feed.copyWith(loadingMore: true));
    try {
      final next = await _repository.page(feed.page + 1);
      if (!ref.mounted) return;
      final seen = feed.items.map((item) => item.id).toSet();
      state = AsyncData(
        feed.copyWith(
          items: [
            ...feed.items,
            ...next.items.where((i) => !seen.contains(i.id)),
          ],
          page: next.page,
          lastPage: next.lastPage,
          unreadCount: next.unreadCount,
          loadingMore: false,
        ),
      );
    } catch (_) {
      // Keep what is shown; scrolling again retries.
      if (ref.mounted) state = AsyncData(feed.copyWith(loadingMore: false));
    }
  }

  /// Optimistic; rolls back if the server refuses.
  Future<void> markRead(int id) async {
    final feed = state.value;
    final index = feed?.items.indexWhere((item) => item.id == id) ?? -1;
    if (feed == null || index < 0 || feed.items[index].isRead) return;
    final items = [...feed.items]..[index] = feed.items[index].markedRead();
    state = AsyncData(
      feed.copyWith(items: items, unreadCount: feed.unreadCount - 1),
    );
    try {
      await _repository.markRead(id);
    } catch (_) {
      if (ref.mounted) state = AsyncData(feed);
      rethrow;
    }
  }

  Future<void> markAllRead() async {
    final feed = state.value;
    if (feed == null || feed.unreadCount == 0) return;
    state = AsyncData(
      feed.copyWith(
        items: [for (final item in feed.items) item.markedRead()],
        unreadCount: 0,
      ),
    );
    try {
      await _repository.markAllRead();
    } catch (_) {
      if (ref.mounted) state = AsyncData(feed);
      rethrow;
    }
  }
}
