import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/network/api_client.dart';
import '../../data/repositories/password_recovery_repository_impl.dart';
import '../../domain/repositories/password_recovery_repository.dart';

enum _RecoveryStage { email, reset, done }

/// Three short steps: ask for the email, enter the code and a new password,
/// then confirm. Uses the live `POST /auth/forgot-password` and
/// `/auth/reset-password` unless a repository is passed in (tests, demos).
class ForgotPasswordPage extends StatefulWidget {
  const ForgotPasswordPage({
    super.key,
    this.initialEmail = '',
    this.repository,
  });

  final String initialEmail;
  final PasswordRecoveryRepository? repository;

  @override
  State<ForgotPasswordPage> createState() => _ForgotPasswordPageState();
}

class _ForgotPasswordPageState extends State<ForgotPasswordPage> {
  final _emailKey = GlobalKey<FormState>();
  final _resetKey = GlobalKey<FormState>();
  late final TextEditingController _email;
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  late final PasswordRecoveryRepository _repository =
      widget.repository ?? PasswordRecoveryRepositoryImpl(ApiClient());

  _RecoveryStage _stage = _RecoveryStage.email;
  bool _busy = false;
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _email = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _sendCode() async {
    if (_busy || !(_emailKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _repository.requestReset(email: _email.text.trim());
      if (!mounted) return;
      setState(() => _stage = _RecoveryStage.reset);
    } on ResetRateLimitedException {
      if (!mounted) return;
      _toast('Too many attempts. Please try again later.');
    } catch (_) {
      if (!mounted) return;
      _toast('Unable to send the code. Check your connection and try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resetPassword() async {
    if (_busy || !(_resetKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    setState(() => _busy = true);
    try {
      await _repository.resetPassword(
        email: _email.text.trim(),
        code: _code.text.trim(),
        newPassword: _password.text,
      );
      if (!mounted) return;
      // The new password is not kept around once it has been used.
      _password.clear();
      _confirm.clear();
      _code.clear();
      setState(() => _stage = _RecoveryStage.done);
    } on InvalidResetCodeException {
      if (!mounted) return;
      _toast('That code is incorrect or has expired.');
    } on ResetRateLimitedException {
      if (!mounted) return;
      _toast('Too many attempts. Please try again later.');
    } catch (_) {
      if (!mounted) return;
      _toast('Unable to reset your password. Please try again.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: KeyedSubtree(
                  key: ValueKey(_stage),
                  child: switch (_stage) {
                    _RecoveryStage.email => _emailStage(context),
                    _RecoveryStage.reset => _resetStage(context),
                    _RecoveryStage.done => _doneStage(context),
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _badge(IconData icon) => Align(
        child: Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 30, color: AppTheme.osbrontBlue),
        ),
      );

  Widget _heading(BuildContext context, String title, String body) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.w800,
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          body,
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _busyChild(String label) => _busy
      ? const SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(strokeWidth: 2),
        )
      : Text(label);

  Widget _emailStage(BuildContext context) {
    return Form(
      key: _emailKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _badge(Icons.lock_reset_rounded),
          const SizedBox(height: AppSpacing.xl),
          _heading(
            context,
            'Forgot your password?',
            'Enter the email you signed up with and we will send you a code to reset it.',
          ),
          const SizedBox(height: AppSpacing.xxl),
          TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _sendCode(),
            decoration: const InputDecoration(
              labelText: 'Email address',
              prefixIcon: Icon(Icons.email_outlined),
            ),
            validator: (value) {
              final text = value?.trim() ?? '';
              if (text.isEmpty) return 'Enter your email address';
              if (!text.contains('@')) return 'Enter a valid email address';
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _busy ? null : _sendCode,
            child: _busyChild('Send code'),
          ),
        ],
      ),
    );
  }

  Widget _resetStage(BuildContext context) {
    return Form(
      key: _resetKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _badge(Icons.mark_email_read_outlined),
          const SizedBox(height: AppSpacing.xl),
          _heading(
            context,
            'Check your email',
            'If an account exists for ${_email.text.trim()}, a code is on its way. Enter it below with your new password.',
          ),
          const SizedBox(height: AppSpacing.xxl),
          TextFormField(
            controller: _code,
            keyboardType: TextInputType.number,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.oneTimeCode],
            decoration: const InputDecoration(
              labelText: 'Reset code',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            validator: (value) =>
                (value?.trim().isEmpty ?? true) ? 'Enter the code from your email' : null,
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _password,
            obscureText: _obscure,
            textInputAction: TextInputAction.next,
            decoration: InputDecoration(
              labelText: 'New password',
              prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                tooltip: _obscure ? 'Show password' : 'Hide password',
                onPressed: () => setState(() => _obscure = !_obscure),
                icon: Icon(
                  _obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              ),
            ),
            enableSuggestions: false,
            autocorrect: false,
            validator: (value) {
              final length = (value ?? '').length;
              if (length < 8) return 'Use at least 8 characters';
              if (length > 128) return 'Use 128 characters or fewer';
              return null;
            },
          ),
          const SizedBox(height: AppSpacing.md),
          TextFormField(
            controller: _confirm,
            obscureText: _obscure,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _resetPassword(),
            decoration: const InputDecoration(
              labelText: 'Confirm new password',
              prefixIcon: Icon(Icons.lock_outline),
            ),
            validator: (value) =>
                value != _password.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _busy ? null : _resetPassword,
            child: _busyChild('Reset password'),
          ),
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() => _stage = _RecoveryStage.email),
            child: const Text('Use a different email'),
          ),
        ],
      ),
    );
  }

  Widget _doneStage(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _badge(Icons.check_circle_outline_rounded),
        const SizedBox(height: AppSpacing.xl),
        _heading(
          context,
          'Password updated',
          'You can now sign in with your new password.',
        ),
        const SizedBox(height: AppSpacing.xxl),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Back to sign in'),
        ),
      ],
    );
  }
}
