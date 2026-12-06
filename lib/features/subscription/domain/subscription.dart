/// Read-only: buying and renewing stay on the website.
enum SubscriptionState {
  active,
  upcoming,
  pendingReview,
  pendingPayment,
  rejected,
  expired,
  none,
}

final class SubscriptionPeriod {
  const SubscriptionPeriod({
    required this.planAr,
    required this.planEn,
    required this.gradeAr,
    required this.gradeEn,
    this.startsAt,
    this.endsAt,
  });
  final String planAr;
  final String planEn;
  final String gradeAr;
  final String gradeEn;
  final DateTime? startsAt;
  final DateTime? endsAt;
}

final class PendingPayment {
  const PendingPayment({
    required this.amount,
    required this.currency,
    this.reviewNote,
  });
  final double amount;
  final String currency;
  final String? reviewNote;
}

final class SubscriptionStatus {
  const SubscriptionStatus({
    required this.state,
    this.current,
    this.upcoming,
    this.pending,
  });
  final SubscriptionState state;
  final SubscriptionPeriod? current;
  final SubscriptionPeriod? upcoming;
  final PendingPayment? pending;
}

abstract interface class SubscriptionRepository {
  Future<SubscriptionStatus> status();
}
