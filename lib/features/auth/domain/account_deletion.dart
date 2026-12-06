/// A deletion request in its cooling-off period (or later stages).
final class AccountDeletion {
  const AccountDeletion({
    required this.status,
    required this.scheduledFor,
    required this.canCancel,
    this.reviewNote,
  });

  /// pending, approved, rejected, cancelled or completed.
  final String status;
  final DateTime scheduledFor;
  final bool canCancel;
  final String? reviewNote;

  bool get isOpen => status == 'pending' || status == 'approved';
}
