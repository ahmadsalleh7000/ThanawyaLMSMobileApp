import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show DateFormat;
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/async_body.dart';
import '../../../core/widgets/responsive_content.dart';
import '../domain/account_deletion.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

/// Shared submit plumbing: one request at a time, errors kept for the form.
mixin _Submitting<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final form = GlobalKey<FormState>();
  bool submitting = false;
  Object? error;

  Future<void> submit(Future<void> Function() action) async {
    if (submitting || !form.currentState!.validate()) return;
    setState(() {
      submitting = true;
      error = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) setState(() => error = e);
    } finally {
      if (mounted) setState(() => submitting = false);
    }
  }

  void toast(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  /// A banner for errors that no single field explains.
  List<Widget> banner(AppLocalizations l10n, List<String> fields) => [
    if (error != null && fields.every((f) => fieldError(error, f) == null)) ...[
      FormBanner(message: errorMessage(l10n, error!)),
      const SizedBox(height: AppSpacing.md),
    ],
  ];
}

String? _validEmail(AppLocalizations l10n, String? value) {
  final text = (value ?? '').trim();
  if (text.isEmpty) return l10n.requiredField;
  return text.contains('@') ? null : l10n.invalidEmail;
}

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with _Submitting {
  late final _user = ref.read(sessionControllerProvider).value;
  late final _name = TextEditingController(text: _user?.name);
  late final _email = TextEditingController(text: _user?.email);
  bool _resending = false;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    super.dispose();
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    setState(() => _resending = true);
    try {
      await ref.read(authRepositoryProvider).resendVerification();
      if (mounted) toast(l10n.verificationSent);
    } catch (e) {
      if (mounted) toast(errorMessage(l10n, e));
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = ref.watch(sessionControllerProvider).value;
    if (user == null) return const SizedBox.shrink();
    return Scaffold(
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: ResponsiveContent(
        maxWidth: AppDimensions.formMaxWidth,
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (!user.emailVerified) ...[
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            l10n.emailNotVerified,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Text(l10n.emailNotVerifiedMessage(user.email)),
                        const SizedBox(height: AppSpacing.sm),
                        OutlinedButton.icon(
                          onPressed: _resending ? null : _resend,
                          icon: const Icon(Icons.mark_email_unread_outlined),
                          label: Text(l10n.resendVerification),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
              ],
              ...banner(l10n, ['name', 'email']),
              TextFormField(
                controller: _name,
                enabled: !submitting,
                decoration: InputDecoration(
                  labelText: l10n.fullNameLabel,
                  errorText: fieldError(error, 'name'),
                ),
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: (value) =>
                    (value ?? '').trim().length < 2 ? l10n.nameTooShort : null,
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                controller: _email,
                enabled: !submitting,
                keyboardType: TextInputType.emailAddress,
                textDirection: TextDirection.ltr,
                decoration: InputDecoration(
                  labelText: l10n.emailLabel,
                  helperText: l10n.emailChangeHint,
                  errorText: fieldError(error, 'email'),
                ),
                autofillHints: const [AutofillHints.email],
                validator: (value) => _validEmail(l10n, value),
              ),
              const SizedBox(height: AppSpacing.lg),
              SubmitButton(
                label: l10n.saveChanges,
                busy: submitting,
                onPressed: () => submit(() async {
                  await ref
                      .read(sessionControllerProvider.notifier)
                      .updateProfile(name: _name.text, email: _email.text);
                  if (mounted) toast(l10n.profileSaved);
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ChangePasswordScreen extends ConsumerStatefulWidget {
  const ChangePasswordScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  ConsumerState<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends ConsumerState<ChangePasswordScreen>
    with _Submitting {
  static const _minLength = 8; // Mirrors ChangePasswordRequest.
  final _current = TextEditingController();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.changePasswordTitle)),
      body: ResponsiveContent(
        maxWidth: AppDimensions.formMaxWidth,
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(l10n.changePasswordSubtitle),
              const SizedBox(height: AppSpacing.md),
              ...banner(l10n, ['current_password', 'password']),
              PasswordField(
                controller: _current,
                label: l10n.currentPasswordLabel,
                enabled: !submitting,
                autofillHint: AutofillHints.password,
                textInputAction: TextInputAction.next,
                errorText: fieldError(error, 'current_password'),
                validator: (value) =>
                    (value ?? '').isEmpty ? l10n.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                controller: _password,
                label: l10n.newPasswordLabel,
                enabled: !submitting,
                autofillHint: AutofillHints.newPassword,
                textInputAction: TextInputAction.next,
                errorText: fieldError(error, 'password'),
                validator: (value) => (value ?? '').length < _minLength
                    ? l10n.passwordTooShort(_minLength)
                    : null,
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                controller: _confirmation,
                label: l10n.confirmPasswordLabel,
                enabled: !submitting,
                autofillHint: AutofillHints.newPassword,
                textInputAction: TextInputAction.done,
                validator: (value) =>
                    value != _password.text ? l10n.passwordsDontMatch : null,
              ),
              const SizedBox(height: AppSpacing.lg),
              SubmitButton(
                label: l10n.savePassword,
                busy: submitting,
                onPressed: () => submit(() async {
                  await ref
                      .read(authRepositoryProvider)
                      .changePassword(
                        current: _current.text,
                        password: _password.text,
                        confirmation: _confirmation.text,
                      );
                  if (!mounted) return;
                  toast(l10n.passwordChanged);
                  widget.onDone();
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

final accountDeletionProvider = FutureProvider.autoDispose<AccountDeletion?>((
  ref,
) {
  ref.watch(sessionUserIdProvider);
  return ref.watch(authRepositoryProvider).deletionStatus();
});

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  ConsumerState<DeleteAccountScreen> createState() =>
      _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen>
    with _Submitting {
  final _password = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _password.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (!form.currentState!.validate()) return;
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteConfirmTitle),
        content: Text(l10n.deleteConfirmMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.deleteAccountButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await submit(() async {
      await ref
          .read(authRepositoryProvider)
          .requestDeletion(password: _password.text, reason: _reason.text);
      _password.clear();
      ref.invalidate(accountDeletionProvider);
    });
  }

  Future<void> _cancel() async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref.read(authRepositoryProvider).cancelDeletion();
      ref.invalidate(accountDeletionProvider);
      if (mounted) toast(l10n.deletionCancelled);
    } catch (e) {
      if (mounted) toast(errorMessage(l10n, e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.deleteAccountTitle)),
      body: AsyncBody(
        value: ref.watch(accountDeletionProvider),
        onRetry: () => ref.invalidate(accountDeletionProvider),
        data: (deletion) => ResponsiveContent(
          maxWidth: AppDimensions.formMaxWidth,
          child: deletion != null && deletion.isOpen
              ? Card(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.lg),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Semantics(
                          header: true,
                          liveRegion: true,
                          child: Text(
                            l10n.deletionScheduled(
                              DateFormat.yMMMd(
                                Localizations.localeOf(context).toLanguageTag(),
                              ).format(deletion.scheduledFor),
                            ),
                            style: theme.textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(l10n.deletionScheduledMessage),
                        if (deletion.canCancel) ...[
                          const SizedBox(height: AppSpacing.lg),
                          OutlinedButton(
                            onPressed: _cancel,
                            child: Text(l10n.cancelDeletion),
                          ),
                        ],
                      ],
                    ),
                  ),
                )
              : Form(
                  key: form,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(l10n.deleteAccountIntro),
                      const SizedBox(height: AppSpacing.lg),
                      ...banner(l10n, ['current_password']),
                      PasswordField(
                        controller: _password,
                        label: l10n.currentPasswordLabel,
                        enabled: !submitting,
                        autofillHint: AutofillHints.password,
                        textInputAction: TextInputAction.next,
                        errorText: fieldError(error, 'current_password'),
                        validator: (value) =>
                            (value ?? '').isEmpty ? l10n.requiredField : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      TextFormField(
                        controller: _reason,
                        enabled: !submitting,
                        maxLength: 1000,
                        maxLines: 3,
                        decoration: InputDecoration(
                          labelText: l10n.deleteReasonLabel,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.error,
                          foregroundColor: theme.colorScheme.onError,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: submitting ? null : _request,
                        child: Text(l10n.deleteAccountButton),
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
