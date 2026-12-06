import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import 'auth_layout.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

/// Accounts issued a temporary password must replace it before anything else.
class ForcedPasswordScreen extends ConsumerStatefulWidget {
  const ForcedPasswordScreen({super.key});

  @override
  ConsumerState<ForcedPasswordScreen> createState() =>
      _ForcedPasswordScreenState();
}

class _ForcedPasswordScreenState extends ConsumerState<ForcedPasswordScreen> {
  static const _minLength = 8; // Mirrors SetForcedPasswordRequest.
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  final _confirmation = TextEditingController();
  bool _submitting = false;
  Object? _error;

  @override
  void dispose() {
    _password.dispose();
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref
          .read(sessionControllerProvider.notifier)
          .setForcedPassword(
            password: _password.text,
            confirmation: _confirmation.text,
          );
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final passwordError = fieldError(_error, 'password');
    return AuthLayout(
      title: l10n.newPasswordTitle,
      subtitle: l10n.newPasswordSubtitle,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_error != null && passwordError == null) ...[
              FormBanner(message: errorMessage(l10n, _error!)),
              const SizedBox(height: AppSpacing.md),
            ],
            PasswordField(
              controller: _password,
              label: l10n.newPasswordLabel,
              enabled: !_submitting,
              autofillHint: AutofillHints.newPassword,
              textInputAction: TextInputAction.next,
              errorText: passwordError,
              validator: (value) => (value ?? '').length < _minLength
                  ? l10n.passwordTooShort(_minLength)
                  : null,
            ),
            const SizedBox(height: AppSpacing.md),
            PasswordField(
              controller: _confirmation,
              label: l10n.confirmPasswordLabel,
              enabled: !_submitting,
              autofillHint: AutofillHints.newPassword,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => _submit(),
              validator: (value) =>
                  value != _password.text ? l10n.passwordsDontMatch : null,
            ),
            const SizedBox(height: AppSpacing.lg),
            SubmitButton(
              label: l10n.savePassword,
              busy: _submitting,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: _submitting
                  ? null
                  : () => ref.read(sessionControllerProvider.notifier).logout(),
              child: Text(l10n.signOut),
            ),
          ],
        ),
      ),
    );
  }
}
