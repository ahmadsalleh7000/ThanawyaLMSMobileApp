import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/errors/app_failure.dart';
import '../../../core/l10n/failure_message.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/widgets/external_link.dart';
import '../../../core/theme/app_tokens.dart';
import 'auth_layout.dart';
import 'auth_widgets.dart';
import 'session_controller.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({
    super.key,
    required this.onForgotPassword,
    this.registerUrl,
  });
  final VoidCallback onForgotPassword;

  /// Website registration page; null when no website is configured.
  final Uri? registerUrl;

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _identity = TextEditingController();
  final _password = TextEditingController();
  bool _submitting = false;
  Object? _error;

  @override
  void dispose() {
    _identity.dispose();
    _password.dispose();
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
          .login(identity: _identity.text, password: _password.text);
      TextInput.finishAutofillContext();
    } catch (error) {
      if (mounted) setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final identityError =
        fieldError(_error, 'identity') ?? fieldError(_error, 'email');
    // Field messages explain credential problems; other failures get a banner.
    final banner = _error != null && identityError == null
        ? errorMessage(l10n, _error!)
        : null;
    return AuthLayout(
      title: l10n.loginTitle,
      subtitle: l10n.loginSubtitle,
      child: AutofillGroup(
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (banner != null) ...[
                FormBanner(message: banner),
                const SizedBox(height: AppSpacing.md),
              ],
              TextFormField(
                controller: _identity,
                enabled: !_submitting,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                autofillHints: const [
                  AutofillHints.email,
                  AutofillHints.username,
                  AutofillHints.telephoneNumber,
                ],
                decoration: InputDecoration(
                  labelText: l10n.identityLabel,
                  hintText: l10n.identityHint,
                  prefixIcon: const Icon(Icons.alternate_email_rounded),
                  errorText: identityError,
                  errorMaxLines: 3,
                ),
                validator: (value) =>
                    (value ?? '').trim().isEmpty ? l10n.requiredField : null,
              ),
              const SizedBox(height: AppSpacing.md),
              PasswordField(
                controller: _password,
                label: l10n.passwordLabel,
                enabled: !_submitting,
                autofillHint: AutofillHints.password,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                validator: (value) =>
                    (value ?? '').isEmpty ? l10n.requiredField : null,
              ),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: _submitting ? null : widget.onForgotPassword,
                  child: Text(l10n.forgotPassword),
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              SubmitButton(
                label: l10n.signIn,
                busy: _submitting,
                onPressed: _submit,
              ),
              const SizedBox(height: AppSpacing.lg),
              Text(
                l10n.registrationOnWebsite,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              if (widget.registerUrl case final url?)
                TextButton.icon(
                  onPressed: () => openExternal(context, url.toString()),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: Text(l10n.registerOnWebsite),
                ),
              if (_error case AppFailure(
                kind: FailureKind.rateLimited,
                :final retryAfter?,
              ))
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.sm),
                  child: Text(
                    l10n.retryAfterSeconds(retryAfter.inSeconds),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
