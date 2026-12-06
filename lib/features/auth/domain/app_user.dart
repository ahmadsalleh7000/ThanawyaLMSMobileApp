enum UserRole { student, parent, teacher, unsupported }

/// The narrow account view the app needs; the server model has more fields.
final class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.mustChangePassword = false,
    this.paymentOnly = false,
    this.emailVerified = true,
  });
  final int id;
  final String name;
  final String email;
  final UserRole role;

  /// Server answers 409 `password_change_required` until a new one is set.
  final bool mustChangePassword;

  /// Registration under payment review/rejected: only billing/support allowed.
  final bool paymentOnly;

  final bool emailVerified;

  bool get canLearn =>
      role == UserRole.student && !paymentOnly && !mustChangePassword;

  String get initials {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty);
    return parts
        .take(2)
        .map((p) => String.fromCharCode(p.runes.first))
        .join()
        .toUpperCase();
  }
}
