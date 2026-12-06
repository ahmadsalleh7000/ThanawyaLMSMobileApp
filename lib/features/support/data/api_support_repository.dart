import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/support.dart';

final class ApiSupportRepository
    implements SupportRepository, NotificationSettingsRepository {
  const ApiSupportRepository(this._dio);
  final Dio _dio;

  static String _ticket(String id) =>
      'support/tickets/${Uri.encodeComponent(id)}';

  @override
  Future<List<Ticket>> tickets() => apiCall(() async {
    // shortcut: first page only (newest tickets); add paging if students
    // ever keep more than one page of requests.
    final response = await _dio.get<Object?>('support/tickets');
    return jsonMaps(
      jsonMap(response.data)['data'],
    ).map(parseTicket).whereType<Ticket>().toList();
  });

  @override
  Future<(Ticket, List<TicketMessage>)> ticket(String id) => apiCall(() async {
    final response = await _dio.get<Object?>(_ticket(id));
    final body = jsonMap(response.data);
    return (
      parseTicket(jsonMap(body['data']))!,
      jsonMaps(body['messages']).map(parseMessage).toList(),
    );
  });

  static Future<MultipartFile?> _file(TicketImage? image) async => image == null
      ? null
      : MultipartFile.fromFile(image.path, filename: image.name);

  @override
  Future<Ticket> create({
    required String subject,
    required String category,
    required bool urgent,
    required String message,
    TicketImage? image,
  }) => apiCall(() async {
    final attachment = await _file(image);
    final response = await _dio.post<Object?>(
      'support/tickets',
      data: FormData.fromMap({
        'subject': subject.trim(),
        'category': category,
        'priority': urgent ? 'urgent' : 'normal',
        'message': message.trim(),
        'attachment': ?attachment,
      }),
    );
    return parseTicket(jsonMap(jsonMap(response.data)['data']))!;
  });

  @override
  Future<void> reply(String id, String message, {TicketImage? image}) =>
      apiCall(() async {
        final attachment = await _file(image);
        await _dio.post<Object?>(
          '${_ticket(id)}/messages',
          data: FormData.fromMap({
            'message': message.trim(),
            'attachment': ?attachment,
          }),
        );
      });

  @override
  Future<NotificationSettings> load() => apiCall(() async {
    final response = await _dio.get<Object?>('me/notification-preferences');
    return parseSettings(jsonMap(jsonMap(response.data)['data']));
  });

  @override
  Future<NotificationSettings> save(NotificationSettings s) =>
      apiCall(() async {
        final response = await _dio.put<Object?>(
          'me/notification-preferences',
          data: {
            'payment_updates': s.paymentUpdates,
            'course_updates': s.courseUpdates,
            'learning_reminders': s.learningReminders,
            'parent_progress_summaries': s.parentSummaries,
            'quiet_hours_enabled': s.quietHours,
            'quiet_hours_start': s.quietStart,
            'quiet_hours_end': s.quietEnd,
            'reminder_time': s.reminderTime,
            'weekly_summary_day': s.weeklySummaryDay,
            'timezone': s.timezone,
          },
        );
        return parseSettings(jsonMap(jsonMap(response.data)['data']));
      });
}

Ticket? parseTicket(Map<String, Object?> json) {
  final id = jsonString(json['id']);
  if (id == null) return null;
  return Ticket(
    id: id,
    subject: jsonString(json['subject']) ?? '',
    category: jsonString(json['category']) ?? 'other',
    priority: jsonString(json['priority']) ?? 'normal',
    status: jsonString(json['status']) ?? 'open',
    lastMessageAt: jsonDate(json['lastMessageAt']),
  );
}

TicketMessage parseMessage(Map<String, Object?> json) => TicketMessage(
  id: jsonInt(json['id']),
  body: jsonString(json['body']) ?? '',
  author: jsonString(json['author']) ?? '',
  fromStaff: jsonString(json['authorRole']) != 'student',
  attachmentName: jsonString(jsonMap(json['attachment'])['name']),
  createdAt: jsonDate(json['createdAt']),
);

String _time(Object? value, String fallback) {
  final text = jsonString(value);
  return text != null && RegExp(r'^\d{2}:\d{2}$').hasMatch(text)
      ? text
      : fallback;
}

NotificationSettings parseSettings(Map<String, Object?> json) {
  bool flag(String key) => json[key] == null || jsonBool(json[key]);
  return NotificationSettings(
    paymentUpdates: flag('paymentUpdates'),
    courseUpdates: flag('courseUpdates'),
    learningReminders: flag('learningReminders'),
    parentSummaries: flag('parentProgressSummaries'),
    quietHours: jsonBool(json['quietHoursEnabled']),
    quietStart: _time(json['quietHoursStart'], '22:00'),
    quietEnd: _time(json['quietHoursEnd'], '07:00'),
    reminderTime: _time(json['reminderTime'], '18:00'),
    weeklySummaryDay: jsonInt(json['weeklySummaryDay'], 5).clamp(0, 6),
    timezone: jsonString(json['timezone']) ?? 'Africa/Cairo',
  );
}
