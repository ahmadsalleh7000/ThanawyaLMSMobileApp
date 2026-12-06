import 'package:dio/dio.dart';
import '../../../core/network/api_failure_mapper.dart';
import '../../../core/network/json_read.dart';
import '../domain/subscription.dart';

final class ApiSubscriptionRepository implements SubscriptionRepository {
  const ApiSubscriptionRepository(this._dio);
  final Dio _dio;

  @override
  Future<SubscriptionStatus> status() => apiCall(() async {
    final response = await _dio.get<Object?>('me/subscription');
    return parseSubscription(jsonMap(jsonMap(response.data)['data']));
  });
}

SubscriptionStatus parseSubscription(Map<String, Object?> json) {
  final pending = jsonMap(json['pendingOrder']);
  return SubscriptionStatus(
    state: switch (jsonString(json['state'])) {
      'active' => SubscriptionState.active,
      'upcoming' => SubscriptionState.upcoming,
      'pending_review' => SubscriptionState.pendingReview,
      'pending_payment' => SubscriptionState.pendingPayment,
      'rejected' => SubscriptionState.rejected,
      'expired' => SubscriptionState.expired,
      _ => SubscriptionState.none,
    },
    current: _period(json['current']),
    upcoming: _period(json['upcoming']),
    pending: pending.isEmpty
        ? null
        : PendingPayment(
            amount: jsonDouble(pending['amount']),
            currency: jsonString(pending['currency']) ?? 'EGP',
            reviewNote: jsonString(pending['reviewNote']),
          ),
  );
}

SubscriptionPeriod? _period(Object? value) {
  final json = jsonMap(value);
  if (json.isEmpty) return null;
  final plan = jsonMap(json['plan']);
  final grade = jsonMap(json['grade']);
  return SubscriptionPeriod(
    planAr: jsonString(plan['nameAr']) ?? '',
    planEn: jsonString(plan['nameEn']) ?? '',
    gradeAr: jsonString(grade['nameAr']) ?? '',
    gradeEn: jsonString(grade['nameEn']) ?? '',
    startsAt: jsonDate(json['startsAt']),
    endsAt: jsonDate(json['endsAt']),
  );
}
