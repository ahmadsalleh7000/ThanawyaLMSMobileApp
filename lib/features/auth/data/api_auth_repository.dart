import 'package:dio/dio.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../../../core/storage/token_store.dart';
import '../domain/account_deletion.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

final class ApiAuthRepository implements AuthRepository {
  ApiAuthRepository(this._dio, this._tokens);
  final Dio _dio;
  final TokenStore _tokens;

  @override
  Future<AppUser?> restore() async {
    final token = await _tokens.read();
    if (token == null || token.isEmpty) return null;
    try {
      final response = await apiCall(() => _dio.get<Object?>('auth/me'));
      return parseUser(response.data);
    } on AppFailure catch (failure) {
      if (failure.kind != FailureKind.unauthenticated) rethrow;
      await _tokens.clear();
      return null;
    }
  }

  @override
  Future<AppUser> login({
    required String identity,
    required String password,
  }) async {
    final response = await apiCall(
      () => _dio.post<Object?>(
        'auth/login',
        data: {
          'identity': identity.trim(),
          'password': password,
          'device_name': 'tebyan-mobile',
        },
      ),
    );
    final body = jsonMap(response.data);
    final token = jsonString(body['token']);
    if (token == null) throw AppFailure(kind: FailureKind.unknown);
    await _tokens.write(token);
    return parseUser(body['user'], paymentOnly: jsonBool(body['paymentOnly']));
  }

  @override
  Future<void> logout() async {
    try {
      await _dio.post<Object?>('auth/logout');
    } catch (_) {
      // Offline or already revoked: the local session must still end.
    } finally {
      await _tokens.clear();
    }
  }

  @override
  Future<AppUser> setForcedPassword({
    required String password,
    required String confirmation,
  }) async {
    final response = await apiCall(
      () => _dio.put<Object?>(
        'auth/forced-password',
        data: {'password': password, 'password_confirmation': confirmation},
      ),
    );
    return parseUser(jsonMap(response.data)['user']);
  }

  @override
  Future<void> requestPasswordReset(String email) => apiCall(
    () => _dio.post<Object?>(
      'auth/forgot-password',
      data: {'email': email.trim()},
    ),
  );

  @override
  Future<AppUser> updateProfile({
    required String name,
    required String email,
  }) async {
    final response = await apiCall(
      () => _dio.patch<Object?>(
        'auth/profile',
        data: {'name': name.trim(), 'email': email.trim()},
      ),
    );
    return parseUser(jsonMap(response.data)['user']);
  }

  @override
  Future<void> changePassword({
    required String current,
    required String password,
    required String confirmation,
  }) => apiCall(
    () => _dio.put<Object?>(
      'auth/password',
      data: {
        'current_password': current,
        'password': password,
        'password_confirmation': confirmation,
      },
    ),
  );

  @override
  Future<void> resendVerification() =>
      apiCall(() => _dio.post<Object?>('auth/email/verification-notification'));

  @override
  Future<AccountDeletion?> deletionStatus() async {
    final response = await apiCall(
      () => _dio.get<Object?>('auth/privacy/deletion'),
    );
    return parseDeletion(jsonMap(response.data)['data']);
  }

  @override
  Future<AccountDeletion> requestDeletion({
    required String password,
    String? reason,
  }) async {
    final response = await apiCall(
      () => _dio.post<Object?>(
        'auth/privacy/deletion',
        data: {
          'current_password': password,
          if (reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      ),
    );
    return parseDeletion(jsonMap(response.data)['data']) ??
        (throw AppFailure(kind: FailureKind.unknown));
  }

  @override
  Future<AccountDeletion> cancelDeletion() async {
    final response = await apiCall(
      () => _dio.delete<Object?>('auth/privacy/deletion'),
    );
    return parseDeletion(jsonMap(response.data)['data']) ??
        (throw AppFailure(kind: FailureKind.unknown));
  }

  @override
  Future<bool> discardIfCurrent(String token) async {
    if (await _tokens.read() != token) return false;
    await _tokens.clear();
    return true;
  }
}

AppUser parseUser(Object? value, {bool paymentOnly = false}) {
  final json = jsonMap(value);
  final id = jsonInt(json['id'], -1);
  if (id < 0) throw AppFailure(kind: FailureKind.unknown);
  return AppUser(
    id: id,
    name: jsonString(json['name']) ?? '',
    email: jsonString(json['email']) ?? '',
    role: switch (json['role']) {
      'student' => UserRole.student,
      'parent' => UserRole.parent,
      'teacher' => UserRole.teacher,
      _ => UserRole.unsupported,
    },
    mustChangePassword: jsonBool(json['must_change_password']),
    paymentOnly: paymentOnly || jsonBool(json['payment_only']),
    emailVerified: json['email_verified_at'] != null,
  );
}

AccountDeletion? parseDeletion(Object? value) {
  final json = jsonMap(value);
  final scheduled = jsonDate(json['scheduledFor']);
  if (json.isEmpty || scheduled == null) return null;
  return AccountDeletion(
    status: jsonString(json['status']) ?? 'pending',
    scheduledFor: scheduled,
    canCancel: jsonBool(json['canCancel']),
    reviewNote: jsonString(json['reviewNote']),
  );
}
