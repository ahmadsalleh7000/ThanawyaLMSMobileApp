final class AppNotification {
  const AppNotification({
    required this.id,
    required this.date,
    this.title,
    this.titleAr,
    this.message,
    this.messageAr,
    this.isRead = false,
  });
  final int id;
  final DateTime date;
  final String? title;
  final String? titleAr;
  final String? message;
  final String? messageAr;
  final bool isRead;

  AppNotification markedRead() => AppNotification(
    id: id,
    date: date,
    title: title,
    titleAr: titleAr,
    message: message,
    messageAr: messageAr,
    isRead: true,
  );
}

final class NotificationPage {
  const NotificationPage({
    required this.items,
    required this.page,
    required this.lastPage,
    required this.unreadCount,
  });
  final List<AppNotification> items;
  final int page;
  final int lastPage;
  final int unreadCount;
}

abstract interface class NotificationRepository {
  Future<NotificationPage> page(int page);
  Future<void> markRead(int id);
  Future<void> markAllRead();
}
