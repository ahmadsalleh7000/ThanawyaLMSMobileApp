import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/notifications.dart';

final class ApiNotificationRepository implements NotificationRepository {
  ApiNotificationRepository(this._dio);
  final Dio _dio;

  @override
  Future<NotificationPage> page(int page) async {
    final response = await apiCall(
      () => _dio.get<Object?>(
        'me/notifications',
        queryParameters: {'page': page},
      ),
    );
    return parseNotificationPage(jsonMap(response.data));
  }

  @override
  Future<void> markRead(int id) =>
      apiCall(() => _dio.patch<Object?>('me/notifications/$id/read'));

  @override
  Future<void> markAllRead() =>
      apiCall(() => _dio.post<Object?>('me/notifications/read-all'));
}

NotificationPage parseNotificationPage(Map<String, Object?> json) {
  final meta = jsonMap(json['meta']);
  return NotificationPage(
    items: [
      for (final item in jsonMaps(json['data']))
        AppNotification(
          id: jsonInt(item['id']),
          date: jsonDate(item['date']) ?? DateTime.now(),
          title: jsonString(item['title']),
          titleAr: jsonString(item['titleAr']),
          message: jsonString(item['message']),
          messageAr: jsonString(item['messageAr']),
          isRead: jsonBool(item['isRead']),
        ),
    ],
    page: jsonInt(meta['currentPage'], 1),
    lastPage: jsonInt(meta['lastPage'], 1),
    unreadCount: jsonInt(meta['unreadCount']),
  );
}
