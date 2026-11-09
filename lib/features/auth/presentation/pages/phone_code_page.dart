import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/staging_badge.dart';
import '../../../../core/network/api_error_message.dart';
import '../../../../core/phone/ng_phone.dart';
import '../../domain/repositories/phone_verification_repository.dart';

/// Asks for the 6-digit code texted to a phone number (contract update #9, A).
///
/// The number is shown masked, the code is never logged or kept, and the
/// resend message is the same whether or not the number belongs to anyone.
class PhoneCodePage extends StatefulWidget {
  const PhoneCodePage({
    required this.phone,
    required this.repository,
    required this.onVerified,
    this.resendCooldown = const Duration(seconds: 60),
    this.clock = DateTime.now,
    super.key,
  });

  /// E.164, for example `+2348031234567`.
  final String phone;
  final PhoneVerificationRepository repository;
  final VoidCallback onVerified;
  final Duration resendCooldown;
  final DateTime Function() clock;

  @override
  State<PhoneCodePage> createState() => _PhoneCodePageState();
}

class _PhoneCodePageState extends State<PhoneCodePage> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  late DateTime _nextResend;

  @override
  void initState() {
    super.initState();
    // The first code was sent just before this page opened, so the wait
    // starts now, not at the first tap on "Send a new code".
    _nextResend = widget.clock().add(widget.resendCooldown);
  }

  @override
  void dispose() {
    _code.clear();
    _code.dispose();
    super.dispose();
  }

  Future<void> _verify() async {
    final code = _code.text.trim();
    if (_busy) return;
    if (!RegExp(r'^\d{6}$').hasMatch(code)) {
      setState(() => _error = 'Enter the 6-digit code.');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.repository.verify(phone: widget.phone, code: code);
      if (!mounted) return;
      _code.clear();
      // Stop the button's spinner even if the caller keeps this page open.
      setState(() => _busy = false);
      widget.onVerified();
    } on PhoneCodeRejectedException {
      _fail('That code is wrong or has expired. Ask for a new one.');
    } on PhoneRateLimitedException {
      _fail('Too many attempts. Please wait a while and try again.');
    } catch (error) {
      _fail(apiErrorMessage(error, fallback: 'Could not verify. Try again.'));
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = message;
    });
  }

  Future<void> _resend() async {
    if (_busy) return;
    if (widget.clock().isBefore(_nextResend)) {
      setState(() => _error = 'Please wait a moment before asking again.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    String message = 'If this number can receive texts, a new code is on its way.';
    try {
      await widget.repository.sendCode(
        phone: widget.phone,
        purpose: PhoneCodePurpose.verify,
      );
      _nextResend = widget.clock().add(widget.resendCooldown);
    } on PhoneRateLimitedException {
      message = 'Too many codes requested. Please try again later.';
    } catch (error) {
      message = apiErrorMessage(error, fallback: 'Could not send a code.');
    }
    if (!mounted) return;
    setState(() => _busy = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Verify your number'),
        actions: const [
          Padding(
            padding: EdgeInsets.only(right: 16),
            child: Center(child: StagingBadge()),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          children: [
            Text(
              'Enter the code we texted to ${NgPhone.mask(widget.phone)}.',
              style: theme.textTheme.bodyLarge,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _code,
              enabled: !_busy,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              onSubmitted: (_) => _verify(),
              style: theme.textTheme.headlineSmall?.copyWith(letterSpacing: 8),
              decoration: InputDecoration(
                labelText: '6-digit code',
                counterText: '',
                errorText: _error,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _verify,
              child: _busy
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Verify'),
            ),
            TextButton(
              onPressed: _busy ? null : _resend,
              child: const Text('Send a new code'),
            ),
            const SizedBox(height: 8),
            Text(
              'OSBRONT will never ask you to share this code.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
