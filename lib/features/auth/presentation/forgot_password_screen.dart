import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import 'auth_layout.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key, required this.onBack});
  final VoidCallback onBack;

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  bool _submitting = false;
  bool _sent = false;
  Object? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_submitting || !_form.currentState!.validate()) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(_email.text);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final emailError = fieldError(_error, 'email');
    return AuthLayout(
      title: l10n.resetTitle,
      subtitle: l10n.resetSubtitle,
      leading: BackButton(color: Colors.white, onPressed: widget.onBack),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_sent) ...[
              // Neutral by design: never reveals whether an account exists.
              FormBanner(message: l10n.resetSent, success: true),
              const SizedBox(height: AppSpacing.md),
            ] else if (_error != null && emailError == null) ...[
              FormBanner(message: errorMessage(l10n, _error!)),
              const SizedBox(height: AppSpacing.md),
            ],
            TextFormField(
              controller: _email,
              enabled: !_submitting,
              keyboardType: TextInputType.emailAddress,
              autocorrect: false,
              autofillHints: const [AutofillHints.email],
              textInputAction: TextInputAction.done,
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                labelText: l10n.emailLabel,
                prefixIcon: const Icon(Icons.mail_outline_rounded),
                errorText: emailError,
              ),
              validator: (value) {
                final text = (value ?? '').trim();
                if (text.isEmpty) return l10n.requiredField;
                return text.contains('@') ? null : l10n.invalidEmail;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            SubmitButton(
              label: _sent ? l10n.resendLink : l10n.sendResetLink,
              busy: _submitting,
              onPressed: _submit,
            ),
            const SizedBox(height: AppSpacing.sm),
            TextButton(
              onPressed: widget.onBack,
              child: Text(l10n.backToSignIn),
            ),
          ],
        ),
      ),
    );
  }
}
