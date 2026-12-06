import 'account_deletion.dart';
import 'app_user.dart';

abstract interface class AuthRepository {
  /// The signed-in user from a stored token, or null when there is none or it
  /// was revoked. Connectivity failures are thrown, never treated as sign-out.
  Future<AppUser?> restore();

  /// [identity] is an email or Egyptian phone number.
  Future<AppUser> login({required String identity, required String password});

  /// Revokes the server session when reachable and always forgets the token.
  Future<void> logout();

  Future<AppUser> setForcedPassword({
    required String password,
    required String confirmation,
  });

  Future<void> requestPasswordReset(String email);

  /// Forgets the token only if it is still [token] (see API 401 handling).
  Future<bool> discardIfCurrent(String token);

  /// Changing the email clears its verification on the server.
  Future<AppUser> updateProfile({required String name, required String email});

  /// The server signs out every other device; this session stays.
  Future<void> changePassword({
    required String current,
    required String password,
    required String confirmation,
  });

  Future<void> resendVerification();

  Future<AccountDeletion?> deletionStatus();

  Future<AccountDeletion> requestDeletion({
    required String password,
    String? reason,
  });

  Future<AccountDeletion> cancelDeletion();
}
