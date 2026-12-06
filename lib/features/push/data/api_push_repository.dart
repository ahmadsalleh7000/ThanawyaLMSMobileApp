import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../domain/push.dart';

final class ApiPushRepository implements PushRepository {
  const ApiPushRepository(this._dio);
  final Dio _dio;

  @override
  Future<void> register({
    required String token,
    required String platform,
    required String locale,
  }) => apiCall(
    () => _dio.post<void>(
      'me/push-devices',
      data: {'token': token, 'platform': platform, 'locale': locale},
    ),
  );
}
