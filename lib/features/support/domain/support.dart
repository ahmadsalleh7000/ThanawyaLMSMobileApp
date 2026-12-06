final class Ticket {
  const Ticket({
    required this.id,
    required this.subject,
    this.category = 'other',
    this.priority = 'normal',
    this.status = 'open',
    this.lastMessageAt,
  });

  /// The public id (the API never exposes database ids here).
  final String id;
  final String subject;
  final String category;
  final String priority;

  /// open, pending, resolved, closed…
  final String status;
  final DateTime? lastMessageAt;
  bool get closed => status == 'closed';
}

final class TicketMessage {
  const TicketMessage({
    required this.id,
    required this.body,
    required this.author,
    this.fromStaff = false,
    this.attachmentName,
    this.createdAt,
  });
  final int id;
  final String body;
  final String author;
  final bool fromStaff;
  final String? attachmentName;
  final DateTime? createdAt;
}

const ticketCategories = ['technical', 'payment', 'course', 'account', 'other'];

/// An image on the device (server allows jpg/png/webp up to 5 MB).
final class TicketImage {
  const TicketImage({required this.path, required this.name});
  final String path;
  final String name;
}

abstract interface class SupportRepository {
  Future<List<Ticket>> tickets();
  Future<(Ticket, List<TicketMessage>)> ticket(String id);
  Future<Ticket> create({
    required String subject,
    required String category,
    required bool urgent,
    required String message,
    TicketImage? image,
  });
  Future<void> reply(String id, String message, {TicketImage? image});
}

/// Notification settings; the server requires every field on update.
final class NotificationSettings {
  const NotificationSettings({
    this.paymentUpdates = true,
    this.courseUpdates = true,
    this.learningReminders = true,
    this.parentSummaries = true,
    this.quietHours = false,
    this.quietStart = '22:00',
    this.quietEnd = '07:00',
    this.reminderTime = '18:00',
    this.weeklySummaryDay = 5,
    this.timezone = 'Africa/Cairo',
  });
  final bool paymentUpdates;
  final bool courseUpdates;
  final bool learningReminders;
  final bool parentSummaries;
  final bool quietHours;

  /// HH:mm, Cairo time.
  final String quietStart;
  final String quietEnd;
  final String reminderTime;

  /// 0 = Sunday … 6 = Saturday.
  final int weeklySummaryDay;
  final String timezone;

  NotificationSettings copyWith({
    bool? paymentUpdates,
    bool? courseUpdates,
    bool? learningReminders,
    bool? quietHours,
    String? quietStart,
    String? quietEnd,
    String? reminderTime,
  }) => NotificationSettings(
    paymentUpdates: paymentUpdates ?? this.paymentUpdates,
    courseUpdates: courseUpdates ?? this.courseUpdates,
    learningReminders: learningReminders ?? this.learningReminders,
    parentSummaries: parentSummaries,
    quietHours: quietHours ?? this.quietHours,
    quietStart: quietStart ?? this.quietStart,
    quietEnd: quietEnd ?? this.quietEnd,
    reminderTime: reminderTime ?? this.reminderTime,
    weeklySummaryDay: weeklySummaryDay,
    timezone: timezone,
  );
}

abstract interface class NotificationSettingsRepository {
  Future<NotificationSettings> load();
  Future<NotificationSettings> save(NotificationSettings settings);
}
