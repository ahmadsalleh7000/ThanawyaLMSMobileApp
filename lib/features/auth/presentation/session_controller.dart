import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/app_user.dart';
import '../domain/auth_repository.dart';

/// Supplied by the composition root; tests override it with a fake.
final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => throw StateError('AuthRepository must be supplied by bootstrap.'),
);

/// null = signed out. Loading = restoring a stored session at launch.
final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, AppUser?>(SessionController.new);

/// User-scoped data providers watch this so an account switch or sign-out
/// discards every cached response that belonged to the previous user.
final sessionUserIdProvider = Provider<int?>(
  (ref) => ref.watch(sessionControllerProvider.select((s) => s.value?.id)),
);

final class SessionController extends AsyncNotifier<AppUser?> {
  AuthRepository get _repository => ref.read(authRepositoryProvider);

  @override
  Future<AppUser?> build() => _repository.restore();

  /// Throws [AppFailure] for the form to show; state changes only on success.
  Future<void> login({
    required String identity,
    required String password,
  }) async {
    final user = await _repository.login(
      identity: identity,
      password: password,
    );
    if (ref.mounted) state = AsyncData(user);
  }

  Future<void> setForcedPassword({
    required String password,
    required String confirmation,
  }) async {
    final user = await _repository.setForcedPassword(
      password: password,
      confirmation: confirmation,
    );
    if (ref.mounted) state = AsyncData(user);
  }

  Future<void> updateProfile({
    required String name,
    required String email,
  }) async {
    final user = await _repository.updateProfile(name: name, email: email);
    if (ref.mounted) state = AsyncData(user);
  }

  Future<void> logout() async {
    await _repository.logout();
    if (ref.mounted) state = const AsyncData(null);
  }

  /// Called by the HTTP layer for a 401 carrying [token].
  Future<void> handleUnauthorized(String token) async {
    if (await _repository.discardIfCurrent(token) && ref.mounted) {
      state = const AsyncData(null);
    }
  }

  void retry() => ref.invalidateSelf();
}
