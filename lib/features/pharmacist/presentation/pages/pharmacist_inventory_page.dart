import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../../../core/network/api_error_message.dart';
import '../../domain/entities/inventory_item.dart';
import '../../domain/repositories/pharmacist_inventory_repository.dart';

/// Price and stock for the pharmacist's own pharmacy. The server decides which
/// pharmacy that is, so nothing here names one.
class PharmacistInventoryPage extends StatefulWidget {
  const PharmacistInventoryPage({
    required this.repository,
    this.showAppBar = true,
    super.key,
  });

  final PharmacistInventoryRepository repository;
  final bool showAppBar;

  @override
  State<PharmacistInventoryPage> createState() =>
      _PharmacistInventoryPageState();
}

class _PharmacistInventoryPageState extends State<PharmacistInventoryPage> {
  List<InventoryItem>? _items;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final items = await widget.repository.list();
      if (!mounted) return;
      setState(() => _items = items);
    } catch (error) {
      if (!mounted) return;
      setState(() => _error = error);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _edit(InventoryItem item) async {
    final saved = await showModalBottomSheet<InventoryItem>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _EditSheet(item: item, repository: widget.repository),
    );
    if (saved == null || !mounted) return;
    setState(() {
      _items = [
        for (final existing in _items ?? const <InventoryItem>[])
          if (existing.medicineId == saved.medicineId) saved else existing,
      ];
    });
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text('${saved.title} updated')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: widget.showAppBar ? AppBar(title: const Text('Inventory')) : null,
      body: SafeArea(bottom: false, child: _body()),
    );
  }

  Widget _body() {
    if (_loading && _items == null) {
      return const SkeletonWithWakeHint(child: SkeletonList());
    }
    if (_error != null && _items == null) {
      return ErrorState(
        onRetry: _load,
        message: apiErrorMessage(
          _error!,
          fallback: 'Check your connection and try again.',
        ),
      );
    }
    final items = _items ?? const <InventoryItem>[];
    if (items.isEmpty) {
      return const EmptyState(
        icon: Icons.inventory_2_outlined,
        title: 'Nothing in your inventory yet',
        message:
            'An admin adds medicines to the catalog. Once they are there you can '
            'set your own price and stock.',
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(AppSpacing.lg),
        itemCount: items.length,
        separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
        itemBuilder: (context, index) =>
            _InventoryRow(item: items[index], onTap: () => _edit(items[index])),
      ),
    );
  }
}

class _InventoryRow extends StatelessWidget {
  const _InventoryRow({required this.item, required this.onTap});

  final InventoryItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final low = item.stockQuantity > 0 && item.stockQuantity <= 5;

    return Material(
      color: colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(
              color: colors.outlineVariant.withValues(alpha: 0.6),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Text(
                          formatNaira(item.priceKobo),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Text(
                          item.isOutOfStock
                              ? 'Out of stock'
                              : '${item.stockQuantity} in stock',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: item.isOutOfStock
                                ? AppTheme.error
                                : low
                                ? AppTheme.warning
                                : colors.onSurfaceVariant,
                            fontWeight: item.isOutOfStock || low
                                ? FontWeight.w700
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (!item.isAvailable)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.onSurface.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text('Hidden', style: theme.textTheme.labelSmall),
                ),
              const SizedBox(width: AppSpacing.sm),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _EditSheet extends StatefulWidget {
  const _EditSheet({required this.item, required this.repository});

  final InventoryItem item;
  final PharmacistInventoryRepository repository;

  @override
  State<_EditSheet> createState() => _EditSheetState();
}

class _EditSheetState extends State<_EditSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _price = TextEditingController(
    text: (widget.item.priceKobo / 100).toStringAsFixed(2),
  );
  late final TextEditingController _stock = TextEditingController(
    text: '${widget.item.stockQuantity}',
  );
  late bool _available = widget.item.isAvailable;
  bool _saving = false;
  String? _failure;

  @override
  void dispose() {
    _price.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final priceKobo = parseNairaToKobo(_price.text);
    final stock = int.tryParse(_stock.text.trim());
    if (priceKobo == null || stock == null) return;

    setState(() {
      _saving = true;
      _failure = null;
    });
    try {
      final saved = await widget.repository.save(
        medicineId: widget.item.medicineId,
        priceKobo: priceKobo,
        stockQuantity: stock,
        isAvailable: _available,
      );
      if (mounted) Navigator.of(context).pop(saved);
    } on InventoryRejected catch (error) {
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
    final theme = Theme.of(context);

    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.xl,
        right: AppSpacing.xl,
        top: AppSpacing.xl,
        bottom: MediaQuery.viewInsetsOf(context).bottom + AppSpacing.xl,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.item.title,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _price,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Price',
                prefixText: '₦ ',
                helperText: 'What a patient pays for one unit',
              ),
              validator: (value) {
                final kobo = parseNairaToKobo(value ?? '');
                if (kobo == null) return 'Enter an amount, for example 1200.50';
                if (kobo <= 0) return 'The price must be above zero';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            TextFormField(
              controller: _stock,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Stock on hand'),
              validator: (value) {
                final stock = int.tryParse((value ?? '').trim());
                if (stock == null) return 'Enter how many you have';
                if (stock < 0) return 'Stock cannot be negative';
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _available,
              onChanged: (value) => setState(() => _available = value),
              title: const Text('Show to patients'),
              subtitle: const Text(
                'Turn this off to keep it out of the catalog without losing '
                'your price.',
              ),
            ),
            if (_failure != null) ...[
              const SizedBox(height: AppSpacing.md),
              Text(
                _failure!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.error,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.lg),
            FilledButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}
