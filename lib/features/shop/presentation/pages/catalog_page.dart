import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../../coverage/presentation/pages/town_picker_page.dart';
import '../../domain/entities/shop_entities.dart';
import '../controllers/cart_controller.dart';
import '../shop_dependencies.dart';
import '../widgets/shop_widgets.dart';
import 'cart_page.dart';
import 'medicine_detail_page.dart';

/// Browse and search the medicine catalog. Owns the cart for this shopping
/// session and hands it to the pages it opens.
class CatalogPage extends StatefulWidget {
  CatalogPage({ShopDependencies? dependencies, CartController? cart, super.key})
    : dependencies = dependencies ?? ShopDependencies(),
      cart = cart ?? CartController();

  final ShopDependencies dependencies;
  final CartController cart;

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  static const _pageSize = 20;

  final _search = TextEditingController();
  Timer? _debounce;
  List<CatalogMedicine> _items = const [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  String? _category;
  final Set<String> _categories = {};
  int _request = 0;

  @override
  void initState() {
    super.initState();
    // Read the saved town first: the catalog depends on it. After that, any
    // change of town (including the first pick, which swaps the picker for
    // this list while the picker is still finishing) loads the list. Relying
    // on the picker to call back left the skeleton up for good.
    final towns = widget.dependencies.towns;
    towns.addListener(_onTownChanged);
    towns.load().then((_) {
      if (mounted) _onTownChanged();
    });
  }

  String? _loadedTownKey;

  void _onTownChanged() {
    final town = widget.dependencies.towns.town;
    if (town == null) {
      _loadedTownKey = null;
      return;
    }
    final key = '${town.id}:${town.displayName}';
    if (key == _loadedTownKey) return;
    _loadedTownKey = key;
    _load();
  }

  @override
  void dispose() {
    widget.dependencies.towns.removeListener(_onTownChanged);
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Future<void> _load({bool more = false}) async {
    final request = ++_request;
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    try {
      final result = await widget.dependencies.catalog.search(
        query: _search.text,
        category: _category,
        offset: more ? _items.length : 0,
        limit: _pageSize,
        town: widget.dependencies.towns.town?.displayName,
        townId: widget.dependencies.towns.town?.id,
      );
      // A newer search started meanwhile: drop this answer.
      if (!mounted || request != _request) return;
      setState(() {
        _items = more ? [..._items, ...result.items] : result.items;
        _total = result.total;
        if (_category == null && _search.text.trim().isEmpty) {
          _categories
            ..clear()
            ..addAll([
              for (final m in _items)
                if (m.category != null && m.category!.isNotEmpty) m.category!,
            ]);
        }
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() => _error = error);
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  void _pickCategory(String? category) {
    if (_category == category) return;
    _category = category;
    _load();
  }

  Future<void> _openDetail(CatalogMedicine medicine) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => MedicineDetailPage(
          medicine: medicine,
          cart: widget.cart,
          dependencies: widget.dependencies,
        ),
      ),
    );
  }

  void _openCart() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            CartPage(cart: widget.cart, dependencies: widget.dependencies),
      ),
    );
  }

  /// Changing town changes which pharmacies count, so the cart is emptied
  /// (the person is told) and the list reloads.
  Future<void> _changeTown() async {
    final before = widget.dependencies.towns.town;
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TownPickerPage(
          repository: widget.dependencies.coverage,
          location: widget.dependencies.location,
          useIds: widget.dependencies.townIds,
          store: widget.dependencies.towns,
        ),
      ),
    );
    if (!mounted) return;
    final after = widget.dependencies.towns.town;
    if (after == null || after == before) return;
    if (widget.cart.itemCount > 0) {
      widget.cart.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Your cart was emptied because you changed town to ${after.displayName}.',
            ),
          ),
        );
    }
    // The town listener has already started the reload.
  }

  @override
  Widget build(BuildContext context) {
    final towns = widget.dependencies.towns;
    return ListenableBuilder(
      listenable: towns,
      builder: (context, _) {
        if (!towns.isLoaded) {
          return const Scaffold(
            body: SafeArea(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: SkeletonRows(count: 4),
              ),
            ),
          );
        }
        if (towns.town == null) {
          return TownPickerPage(
            repository: widget.dependencies.coverage,
            location: widget.dependencies.location,
            useIds: widget.dependencies.townIds,
            store: towns,
            onChosen: _onTownChanged,
          );
        }
        return _catalog(context);
      },
    );
  }

  Widget _catalog(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Find medicine'),
        actions: [
          ListenableBuilder(
            listenable: widget.cart,
            builder: (context, _) => IconButton(
              tooltip: 'Cart, ${widget.cart.itemCount} items',
              onPressed: _openCart,
              icon: Badge(
                isLabelVisible: widget.cart.itemCount > 0,
                label: Text('${widget.cart.itemCount}'),
                child: const Icon(Icons.shopping_bag_outlined),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.sm,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: TextField(
              controller: _search,
              onChanged: _onSearchChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search medicines',
                prefixIcon: Icon(Icons.search_outlined),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            child: Row(
              children: [
                Icon(Icons.location_on_outlined,
                    size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Delivering to ${widget.dependencies.towns.town?.displayName ?? ''}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: _changeTown,
                  child: const Text('Change'),
                ),
              ],
            ),
          ),
          if (_categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                children: [
                  _CategoryChip(
                    label: 'All',
                    selected: _category == null,
                    onTap: () => _pickCategory(null),
                  ),
                  for (final c in (_categories.toList()..sort()))
                    _CategoryChip(
                      label: c,
                      selected: _category == c,
                      onTap: () => _pickCategory(c),
                    ),
                ],
              ),
            ),
          Expanded(child: _body(theme)),
        ],
      ),
    );
  }

  Widget _body(ThemeData theme) {
    if (_loading) {
      return const SkeletonWithWakeHint(child: SkeletonList());
    }
    if (_error != null) {
      return ErrorState(onRetry: _load);
    }
    if (_items.isEmpty && _category == null && _search.text.trim().isEmpty) {
      // Nothing listed at all yet (a new pharmacy network, or staging).
      return const EmptyState(
        icon: Icons.local_pharmacy_outlined,
        title: 'No medicines yet',
        message:
            'Pharmacies are still adding their medicines. Please check back soon.',
      );
    }
    if (_items.isEmpty) {
      return const EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No medicines found',
        message: 'Try another name, or clear the filter.',
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: _items.length + (_items.length < _total ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index >= _items.length) {
          return Center(
            child: _loadingMore
                ? const SkeletonListRow()
                : TextButton(
                    onPressed: () => _load(more: true),
                    child: const Text('Show more'),
                  ),
          );
        }
        final m = _items[index];
        return _MedicineTile(medicine: m, onTap: () => _openDetail(m));
      },
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}

class _MedicineTile extends StatelessWidget {
  const _MedicineTile({required this.medicine, required this.onTap});

  final CatalogMedicine medicine;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final available = medicine.pharmaciesAvailable > 0;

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
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppTheme.osbrontBlue.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.medication_rounded,
                  color: AppTheme.osbrontBlue,
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      medicine.title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (medicine.dosageForm != null) medicine.dosageForm!,
                        available
                            ? '${medicine.pharmaciesAvailable} pharmacies'
                            : 'Out of stock',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    if (medicine.requiresPrescription) ...[
                      const SizedBox(height: 6),
                      const RxBadge(),
                    ],
                  ],
                ),
              ),
              if (available)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'from',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      formatNaira(medicine.fromPriceKobo),
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}
