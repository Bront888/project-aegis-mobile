import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/payout_account.dart';
import '../../domain/repositories/payout_account_repository.dart';

/// Where this pharmacy's money is settled.
///
/// Security rules this screen follows:
/// - the full account number is never shown once saved, only the last four;
/// - the number is never written to logs, a draft, or any local store;
/// - the bank's name for the account is only ever the one the server returned,
///   and is never sent back as the name to save;
/// - resolving happens only when the pharmacist asks, because the server
///   rate-limits it so it cannot be used to look up strangers.
class PayoutAccountPage extends StatefulWidget {
  const PayoutAccountPage({
    required this.repository,
    this.showAppBar = true,
    super.key,
  });

  final PayoutAccountRepository repository;
  final bool showAppBar;

  @override
  State<PayoutAccountPage> createState() => _PayoutAccountPageState();
}

class _PayoutAccountPageState extends State<PayoutAccountPage> {
  final _accountNumber = TextEditingController();

  List<Bank>? _banks;
  PayoutAccount? _account;
  Bank? _bank;
  String _accountHolder = 'business';
  String _schedule = 'auto';

  /// The name the bank gave, from the server only.
  String? _resolvedName;
  bool _loading = true;
  bool _resolving = false;
  bool _saving = false;
  bool _editing = false;
  Object? _loadError;
  String? _failure;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _accountNumber.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final banks = await widget.repository.banks();
      final account = await widget.repository.current();
      if (!mounted) return;
      setState(() {
        _banks = banks;
        _account = account;
        _editing = account == null;
        if (account != null) {
          _accountHolder = account.accountHolder;
          _schedule = account.settlementSchedule;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadError = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clearResolved() {
    if (_resolvedName != null) setState(() => _resolvedName = null);
  }

  Future<void> _resolve() async {
    final bank = _bank;
    final number = _accountNumber.text.trim();
    if (bank == null) {
      setState(() => _failure = 'Choose your bank first.');
      return;
    }
    if (number.length != 10) {
      setState(() => _failure = 'A Nigerian account number has 10 digits.');
      return;
    }

    setState(() {
      _resolving = true;
      _failure = null;
      _resolvedName = null;
    });
    try {
      final name = await widget.repository.resolve(
        bankCode: bank.code,
        accountNumber: number,
      );
      if (mounted) setState(() => _resolvedName = name);
    } on PayoutRejected catch (error) {
      if (mounted) setState(() => _failure = error.message);
    } catch (error) {
      if (mounted) {
        setState(
          () => _failure = apiErrorMessage(
            error,
            fallback: 'We could not check that account. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _resolving = false);
    }
  }

  Future<void> _save() async {
    final bank = _bank;
    if (bank == null || _resolvedName == null || _saving) return;

    if (_account != null) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Change your payout account?'),
          content: const Text(
            'Payouts keep going to your current account until an admin '
            'approves the change. The owner is told about every change.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Request change'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      final saved = await widget.repository.save(
        bankCode: bank.code,
        accountNumber: _accountNumber.text.trim(),
        accountHolder: _accountHolder,
        settlementSchedule: _schedule,
      );
      if (!mounted) return;
      setState(() {
        _account = saved;
        _editing = false;
        _resolvedName = null;
        // The number leaves the app as soon as it is saved.
        _accountNumber.clear();
        _bank = null;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved.isActive
                ? 'Payout account saved.'
                : 'Change sent for approval.',
          ),
        ),
      );
    } on PayoutRejected catch (error) {
      if (mounted) setState(() => _failure = error.message);
    } catch (error) {
      if (mounted) {
        setState(
          () => _failure = apiErrorMessage(
            error,
            fallback: 'We could not save that. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar
          ? AppBar(title: const Text('Payout account'))
          : null,
      body: SafeArea(bottom: false, child: _body()),
    );
  }

  Widget _body() {
    if (_loading) {
      return const SkeletonWithWakeHint(child: SkeletonDetail());
    }
    if (_loadError != null) {
      return ErrorState(
        onRetry: _load,
        message: apiErrorMessage(
          _loadError!,
          fallback: 'Check your connection and try again.',
        ),
      );
    }

    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        if (_account != null) ...[
          _AccountCard(account: _account!),
          const SizedBox(height: AppSpacing.lg),
          if (!_editing)
            OutlinedButton.icon(
              onPressed: () => setState(() => _editing = true),
              icon: const Icon(Icons.edit_outlined),
              label: const Text('Change account'),
            ),
        ],
        if (_editing) ...[
          if (_account != null) const SizedBox(height: AppSpacing.lg),
          Text(
            _account == null
                ? 'Where should we send your money?'
                : 'New account',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Patients pay OSBRONT through Paystack. Your share is settled '
            'straight to this account; the money never sits with us.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          DropdownButtonFormField<Bank>(
            initialValue: _bank,
            decoration: const InputDecoration(labelText: 'Bank'),
            items: [
              for (final bank in _banks ?? const <Bank>[])
                DropdownMenuItem<Bank>(value: bank, child: Text(bank.name)),
            ],
            onChanged: (bank) {
              setState(() => _bank = bank);
              _clearResolved();
            },
          ),
          const SizedBox(height: AppSpacing.lg),
          TextField(
            controller: _accountNumber,
            keyboardType: TextInputType.number,
            maxLength: 10,
            autocorrect: false,
            enableSuggestions: false,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            onChanged: (_) => _clearResolved(),
            decoration: const InputDecoration(
              labelText: 'Account number',
              counterText: '',
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            onPressed: _resolving ? null : _resolve,
            icon: _resolving
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2.2),
                  )
                : const Icon(Icons.search_rounded),
            label: Text(_resolving ? 'Checking…' : 'Check account name'),
          ),
          if (_resolvedName != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppTheme.success.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.check_circle_rounded,
                    color: AppTheme.success,
                    size: 20,
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  Expanded(
                    child: Text(
                      _resolvedName!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('Account type', style: theme.textTheme.labelLarge),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(value: 'business', label: Text('Business')),
              ButtonSegment<String>(value: 'personal', label: Text('Personal')),
            ],
            selected: {_accountHolder},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _accountHolder = selection.first),
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            'How often should we settle?',
            style: theme.textTheme.labelLarge,
          ),
          const SizedBox(height: AppSpacing.sm),
          SegmentedButton<String>(
            segments: const [
              ButtonSegment<String>(value: 'auto', label: Text('Next day')),
              ButtonSegment<String>(value: 'weekly', label: Text('Weekly')),
              ButtonSegment<String>(value: 'monthly', label: Text('Monthly')),
            ],
            selected: {_schedule},
            showSelectedIcon: false,
            onSelectionChanged: (selection) =>
                setState(() => _schedule = selection.first),
          ),
          if (_failure != null) ...[
            const SizedBox(height: AppSpacing.lg),
            Text(
              _failure!,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.error,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _resolvedName == null || _saving ? null : _save,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.2,
                      color: Colors.white,
                    ),
                  )
                : Text(_account == null ? 'Save account' : 'Request change'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            'Check the name above matches your pharmacy before you save.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }
}

class _AccountCard extends StatelessWidget {
  const _AccountCard({required this.account});

  final PayoutAccount account;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        gradient: AppGradients.hero,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  account.bankName,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color:
                      (account.isActive ? AppTheme.success : AppTheme.warning)
                          .withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  account.isActive ? 'Active' : 'Waiting for approval',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Text(
            account.maskedNumber,
            style: theme.textTheme.titleLarge?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            account.accountName,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: AppTheme.reachCyan,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            switch (account.settlementSchedule) {
              'weekly' => 'Settled weekly',
              'monthly' => 'Settled monthly',
              _ => 'Settled the next business day',
            },
            style: theme.textTheme.bodySmall?.copyWith(
              color: Colors.white.withValues(alpha: 0.8),
            ),
          ),
        ],
      ),
    );
  }
}
