import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/config/app_flags.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/entities/partner_contract.dart';
import '../../domain/repositories/contract_repository.dart';

/// "Sign your contract": the step a pharmacist or courier completes before an
/// admin can approve them (contract update #4).
///
/// The server is the authority on whether a signature is valid. This screen
/// sends only the typed name and the agreement, and signs exactly the contract
/// it showed. Nothing typed or shown here is logged or stored.
class ContractSigningPage extends StatefulWidget {
  const ContractSigningPage({
    required this.user,
    required this.repository,
    required this.onSigned,
    required this.onLogout,
    this.allowDraft = AppFlags.staging,
    super.key,
  });

  final AuthenticatedUser user;
  final ContractRepository repository;

  /// Called once a signature is recorded (or the server says it already was).
  final VoidCallback onSigned;
  final VoidCallback onLogout;

  /// Whether the "DRAFT, NOT FOR SIGNING" placeholder may be signed. False in
  /// production builds.
  final bool allowDraft;

  @override
  State<ContractSigningPage> createState() => _ContractSigningPageState();
}

class _ContractSigningPageState extends State<ContractSigningPage> {
  final _scroll = ScrollController();
  final _name = TextEditingController();

  PartnerContract? _contract;
  ContractProblem? _loadProblem;
  bool _loading = true;

  bool _reachedEnd = false;
  bool _agreed = false;
  bool _signing = false;
  ContractProblem? _signProblem;

  String get _role => widget.user.role == UserRole.courier ? 'courier' : 'pharmacist';

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_checkEnd);
    _name.addListener(_onNameChanged);
    _load();
  }

  void _onNameChanged() => setState(() {});

  @override
  void dispose() {
    _scroll.dispose();
    // The typed name is not kept around after the screen closes. Detach first:
    // clear() notifies, and this element can no longer rebuild.
    _name.removeListener(_onNameChanged);
    _name.clear();
    _name.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadProblem = null;
      _signProblem = null;
      _reachedEnd = false;
      _agreed = false;
    });
    try {
      final contract = await widget.repository.getCurrent(_role);
      if (!mounted) return;
      setState(() {
        _contract = contract;
        _loading = false;
      });
      // Short text that needs no scrolling counts as read.
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkEnd());
    } on ContractException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadProblem = error.problem;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loadProblem = ContractProblem.other;
        _loading = false;
      });
    }
  }

  void _checkEnd() {
    if (_reachedEnd || !_scroll.hasClients) return;
    final position = _scroll.position;
    if (position.maxScrollExtent <= 0 ||
        position.pixels >= position.maxScrollExtent - 8) {
      setState(() => _reachedEnd = true);
    }
  }

  bool get _draftBlocked => (_contract?.isDraft ?? false) && !widget.allowDraft;

  bool get _canSign =>
      !_signing &&
      _contract != null &&
      !_draftBlocked &&
      _reachedEnd &&
      _agreed &&
      _name.text.trim().length >= 2;

  Future<void> _sign() async {
    final contract = _contract;
    if (contract == null || !_canSign) return;
    setState(() {
      _signing = true;
      _signProblem = null;
    });
    try {
      await widget.repository.sign(
        contractId: contract.id,
        signedName: _name.text,
      );
      if (!mounted) return;
      widget.onSigned();
    } on ContractException catch (error) {
      if (!mounted) return;
      if (error.problem == ContractProblem.contractChanged) {
        // A newer version is active: show it, and make the person read it.
        await _load();
        if (mounted) setState(() => _signProblem = ContractProblem.contractChanged);
        return;
      }
      setState(() {
        _signing = false;
        _signProblem = error.problem;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _signing = false;
        _signProblem = ContractProblem.other;
      });
    }
  }

  static String _signMessage(ContractProblem problem) => switch (problem) {
        ContractProblem.nameMismatch =>
          'That doesn’t match the name on your account. Type it exactly as you registered.',
        ContractProblem.contractChanged =>
          'The contract was updated. Please read the new version and sign again.',
        ContractProblem.draft =>
          'This contract isn’t ready to sign yet. We’ll let you know.',
        ContractProblem.rateLimited => 'Too many attempts. Try again shortly.',
        ContractProblem.offline =>
          'Unable to reach OSBRONT. Check your connection and try again.',
        ContractProblem.notReady =>
          'Your contract isn’t ready yet. We’ll let you know.',
        ContractProblem.other => 'Something went wrong. Please try again.',
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Sign your contract')),
      body: SafeArea(child: _body(theme)),
    );
  }

  Widget _body(ThemeData theme) {
    if (_loading) {
      return const SkeletonWithWakeHint(child: SkeletonDetail());
    }

    if (_loadProblem == ContractProblem.notReady) {
      return EmptyState(
        icon: Icons.description_outlined,
        title: 'Your contract isn’t ready yet',
        message: 'We’ll let you know as soon as it is. Check back soon.',
        actionLabel: 'Check again',
        onAction: _load,
      );
    }

    final contract = _contract;
    if (_loadProblem != null || contract == null) {
      return ErrorState(onRetry: _load);
    }

    final colors = theme.colorScheme;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: [
        Text(
          'Partner contract, version ${contract.version}',
          style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          _reachedEnd
              ? 'Thank you. You can sign below.'
              : 'Read to the end to continue.',
          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_draftBlocked) ...[
          _Notice(
            color: AppTheme.error,
            text: 'This is a draft and cannot be signed yet. '
                'Please wait for the final contract.',
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        Container(
          height: 320,
          decoration: BoxDecoration(
            color: colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.outlineVariant.withValues(alpha: 0.6)),
          ),
          child: Scrollbar(
            controller: _scroll,
            child: SingleChildScrollView(
              controller: _scroll,
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: SelectableText(
                contract.text,
                style: theme.textTheme.bodyMedium?.copyWith(height: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        TextField(
          controller: _name,
          enabled: _reachedEnd && !_signing,
          textCapitalization: TextCapitalization.words,
          autocorrect: false,
          enableSuggestions: false,
          // The server accepts a signed name of 2 to 120 characters.
          maxLength: 120,
          decoration: InputDecoration(
            labelText: 'Your full name',
            helperText: 'Type it exactly as you registered: ${widget.user.fullName}',
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _agreed,
          onChanged: _reachedEnd && !_signing
              ? (value) => setState(() => _agreed = value ?? false)
              : null,
          title: const Text('I have read and agree to this contract'),
        ),
        if (_signProblem != null) ...[
          const SizedBox(height: AppSpacing.sm),
          _Notice(color: AppTheme.error, text: _signMessage(_signProblem!)),
        ],
        const SizedBox(height: AppSpacing.lg),
        FilledButton(
          onPressed: _canSign ? _sign : null,
          child: _signing
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Sign contract'),
        ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton(
          onPressed: _signing ? null : widget.onLogout,
          child: const Text('Log out'),
        ),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.color, required this.text});

  final Color color;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Text(text, style: Theme.of(context).textTheme.bodySmall),
    );
  }
}
