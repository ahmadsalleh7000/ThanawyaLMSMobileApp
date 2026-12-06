import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/presentation/session_controller.dart';
import '../domain/subscription.dart';

final subscriptionRepositoryProvider = Provider<SubscriptionRepository>(
  (ref) =>
      throw StateError('SubscriptionRepository must be supplied by bootstrap.'),
);

final subscriptionProvider = FutureProvider.autoDispose<SubscriptionStatus>((
  ref,
) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(subscriptionRepositoryProvider).status();
});
