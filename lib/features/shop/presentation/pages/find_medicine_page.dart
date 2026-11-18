import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/format/money.dart';
import '../../../coverage/presentation/pages/town_picker_page.dart';
import '../../domain/entities/shop_entities.dart';
import '../controllers/cart_controller.dart';
import '../shop_dependencies.dart';
import '../widgets/delivering_in_banner.dart';
import '../widgets/shop_widgets.dart';
import 'cart_page.dart';
import 'medicine_detail_page.dart';

/// Find medicine (Figma "04", approved 16 Nov): every medicine with the
/// pharmacy that sells it and its price, shown at once. There is no "Where are
/// you?" step. A town is only a filter ("Near you") the person can switch on.
class FindMedicinePage extends StatefulWidget {
  FindMedicinePage({
    ShopDependencies? dependencies,
    CartController? cart,
    super.key,
  }) : dependencies = dependencies ?? ShopDependencies(),
       cart = cart ?? CartController();

  final ShopDependencies dependencies;
  final CartController cart;

  @override
  State<FindMedicinePage> createState() => _FindMedicinePageState();
}

class _FindMedicinePageState extends State<FindMedicinePage> {
  static const _pageSize = 20;

  final _search = TextEditingController();
  Timer? _debounce;
  OfferFilters _filters = const OfferFilters();
  List<CatalogOffer> _items = const [];
  int _total = 0;
  bool _loading = true;
  bool _loadingMore = false;
  Object? _error;
  final Set<String> _categories = {};
  int _request = 0;

  @override
  void initState() {
    super.initState();
    widget.dependencies.towns.load();
    _load();
  }

  @override
  void dispose() {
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
      final result = await widget.dependencies.catalog.offers(
        filters: _filters.copyWith(query: _search.text),
        offset: more ? _items.length : 0,
        limit: _pageSize,
      );
      // A newer search started meanwhile: drop this answer.
      if (!mounted || request != _request) return;
      setState(() {
        _items = more ? [..._items, ...result.items] : result.items;
        _total = result.total;
        if (_filters.category == null && _search.text.trim().isEmpty) {
          _categories
            ..clear()
            ..addAll([
              for (final o in _items)
                if (o.category != null && o.category!.isNotEmpty) o.category!,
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

  void _apply(OfferFilters filters) {
    _filters = filters;
    _load();
  }

  void _onSearchChanged(String _) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), _load);
  }

  /// "Near you": uses the town the person already chose. With none chosen it
  /// opens the town list once (the only place a town is asked for here).
  Future<void> _toggleNearYou() async {
    if (_filters.townId != null) {
      _apply(_filters.copyWith(townId: null));
      return;
    }
    final towns = widget.dependencies.towns;
    await towns.load();
    if (!mounted) return;
    if (towns.town?.id == null) {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => TownPickerPage(
            repository: widget.dependencies.coverage,
            location: widget.dependencies.location,
            useIds: widget.dependencies.townIds,
            store: towns,
          ),
        ),
      );
      if (!mounted) return;
    }
    final id = towns.town?.id;
    if (id == null) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Choose your town from the list to see pharmacies near you.')),
        );
      return;
    }
    _apply(_filters.copyWith(townId: id));
  }

  Future<void> _addToCart(CatalogOffer offer) async {
    final cart = widget.cart;
    final medicine = offer.toMedicine();
    final cartOffer = offer.toCartOffer();
    final messenger = ScaffoldMessenger.of(context);

    if (cart.conflictsWith(offer.pharmacyId)) {
      final replace = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Start a new cart?'),
          content: Text(
            'Your cart has items from ${cart.pharmacyName}. '
            'An order can come from one pharmacy only.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Keep my cart'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Start new cart'),
            ),
          ],
        ),
      );
      if (replace != true || !mounted) return;
      cart.replaceWith(medicine, cartOffer);
    } else if (!cart.add(medicine, cartOffer)) {
      messenger.showSnackBar(
        const SnackBar(content: Text('No more of this medicine can be added.')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${offer.title} added'),
          persist: false,
          duration: const Duration(seconds: 3),
          action: SnackBarAction(label: 'View cart', onPressed: _openCart),
        ),
      );
  }

  void _openCart() => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) =>
          CartPage(cart: widget.cart, dependencies: widget.dependencies),
    ),
  );

  void _openDetail(CatalogOffer offer) => Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => MedicineDetailPage(
        medicine: offer.toMedicine(),
        cart: widget.cart,
        dependencies: widget.dependencies,
      ),
    ),
  );

  Future<void> _openFilters() async {
    final result = await showModalBottomSheet<OfferFilters>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _FiltersSheet(filters: _filters),
    );
    if (result != null) _apply(result);
  }

  Future<void> _openPrice() async {
    final result = await showModalBottomSheet<(int?, int?)>(
      context: context,
      showDragHandle: true,
      builder: (_) => _PriceSheet(filters: _filters),
    );
    if (result != null) {
      _apply(
        _filters.copyWith(minPriceKobo: result.$1, maxPriceKobo: result.$2),
      );
    }
  }

  Future<void> _openSort() async {
    final result = await showModalBottomSheet<OfferSort>(
      context: context,
      showDragHandle: true,
      builder: (_) => _SortSheet(current: _filters.sort),
    );
    if (result != null) _apply(_filters.copyWith(sort: result));
  }

  @override
  Widget build(BuildContext context) {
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
                hintText: 'Search medicine, brand or pharmacy',
                prefixIcon: Icon(Icons.search_outlined),
              ),
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              0,
              AppSpacing.lg,
              AppSpacing.sm,
            ),
            child: DeliveringInBanner(),
          ),
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
              children: [
                _FilterChipButton(
                  label: _filters.activeCount > 0
                      ? 'Filters (${_filters.activeCount})'
                      : 'Filters',
                  icon: Icons.tune_rounded,
                  selected: _filters.activeCount > 0,
                  onTap: _openFilters,
                ),
                _FilterChipButton(
                  label: 'Near you',
                  selected: _filters.townId != null,
                  onTap: _toggleNearYou,
                ),
                _FilterChipButton(
                  label: 'Open now',
                  selected: _filters.openNow,
                  onTap: () =>
                      _apply(_filters.copyWith(openNow: !_filters.openNow)),
                ),
                _FilterChipButton(
                  label: 'Price ▾',
                  selected: _filters.hasPrice,
                  onTap: _openPrice,
                ),
                _FilterChipButton(
                  label: 'No prescription',
                  selected: _filters.noPrescription,
                  onTap: () => _apply(
                    _filters.copyWith(noPrescription: !_filters.noPrescription),
                  ),
                ),
                _FilterChipButton(
                  label: 'In stock',
                  selected: _filters.inStock,
                  onTap: () =>
                      _apply(_filters.copyWith(inStock: !_filters.inStock)),
                ),
                _FilterChipButton(
                  label: 'Sort ▾',
                  selected: _filters.sort != OfferSort.price,
                  onTap: _openSort,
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
                  _FilterChipButton(
                    label: 'All',
                    selected: _filters.category == null,
                    onTap: () => _apply(_filters.copyWith(category: null)),
                  ),
                  for (final c in (_categories.toList()..sort()))
                    _FilterChipButton(
                      label: c,
                      selected: _filters.category == c,
                      onTap: () => _apply(_filters.copyWith(category: c)),
                    ),
                ],
              ),
            ),
          Expanded(child: _body(theme)),
        ],
      ),
    );
  }

  bool get _anythingNarrowing =>
      _filters.activeCount > 0 ||
      _filters.category != null ||
      _search.text.trim().isNotEmpty;

  Widget _body(ThemeData theme) {
    if (_loading) return const SkeletonWithWakeHint(child: SkeletonList());
    if (_error != null) return ErrorState(onRetry: _load);
    if (_items.isEmpty && !_anythingNarrowing) {
      return const EmptyState(
        icon: Icons.local_pharmacy_outlined,
        title: 'No medicines yet',
        message:
            'Pharmacies are still adding their medicines. Please check back soon.',
      );
    }
    if (_items.isEmpty) {
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'No medicines found',
        message: 'Try another name, or clear a filter.',
        actionLabel: 'Clear filters',
        onAction: () {
          _search.clear();
          _apply(const OfferFilters());
        },
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.lg),
      itemCount: _items.length + 1 + (_items.length < _total ? 1 : 0),
      separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Text(
            _total == 1 ? '1 result' : '$_total results',
            style: theme.textTheme.labelMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          );
        }
        final i = index - 1;
        if (i >= _items.length) {
          return Center(
            child: _loadingMore
                ? const SkeletonListRow()
                : TextButton(
                    onPressed: () => _load(more: true),
                    child: const Text('Show more'),
                  ),
          );
        }
        final offer = _items[i];
        return _OfferCard(
          offer: offer,
          onTap: () => _openDetail(offer),
          onAdd: () => _addToCart(offer),
        );
      },
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  const _FilterChipButton({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: AppSpacing.sm),
    child: ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 16),
      label: Text(label),
      selected: selected,
      onSelected: (_) => onTap(),
    ),
  );
}

class _OfferCard extends StatelessWidget {
  const _OfferCard({
    required this.offer,
    required this.onTap,
    required this.onAdd,
  });

  final CatalogOffer offer;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final where = [
      offer.pharmacyName,
      if (offer.town != null && offer.town!.isNotEmpty) offer.town!,
    ].join(' · ');
    final stock = [
      offer.lowStock ? 'Low stock' : 'In stock',
      if (!offer.isOpen) 'Closed now',
    ].join(' · ');

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: colors.outlineVariant),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppTheme.softCloud,
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(
                  Icons.medication_outlined,
                  color: AppTheme.osbrontBlue,
                  size: 28,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            offer.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.deepNavy,
                            ),
                          ),
                        ),
                        if (offer.requiresPrescription) ...[
                          const SizedBox(width: 6),
                          const RxBadge(),
                        ],
                      ],
                    ),
                    if (offer.subtitle.isNotEmpty)
                      Text(
                        offer.subtitle,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Container(
                          width: 6,
                          height: 6,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: offer.isOpen
                                ? AppTheme.success
                                : colors.outline,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            where,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatNaira(offer.priceKobo),
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                stock,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: offer.lowStock || !offer.isOpen
                                      ? AppTheme.warning
                                      : AppTheme.success,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          // A closed pharmacy cannot take an order (checkout
                          // would be refused), so it cannot be added.
                          onPressed: offer.isOpen ? onAdd : null,
                          style: FilledButton.styleFrom(
                            minimumSize: const Size(51, 34),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                          ),
                          child: Text(offer.isOpen ? 'Add' : 'Closed'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FiltersSheet extends StatefulWidget {
  const _FiltersSheet({required this.filters});

  final OfferFilters filters;

  @override
  State<_FiltersSheet> createState() => _FiltersSheetState();
}

class _FiltersSheetState extends State<_FiltersSheet> {
  late OfferFilters _f = widget.filters;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          0,
          AppSpacing.xl,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filters',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Open now'),
              value: _f.openNow,
              onChanged: (v) => setState(() => _f = _f.copyWith(openNow: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('No prescription needed'),
              value: _f.noPrescription,
              onChanged: (v) =>
                  setState(() => _f = _f.copyWith(noPrescription: v)),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('In stock'),
              value: _f.inStock,
              onChanged: (v) => setState(() => _f = _f.copyWith(inStock: v)),
            ),
            const SizedBox(height: AppSpacing.md),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(
                      _f.copyWith(
                        openNow: false,
                        noPrescription: false,
                        inStock: false,
                        townId: null,
                        minPriceKobo: null,
                        maxPriceKobo: null,
                      ),
                    ),
                    child: const Text('Reset'),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: FilledButton(
                    onPressed: () => Navigator.of(context).pop(_f),
                    child: const Text('Apply'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PriceSheet extends StatelessWidget {
  const _PriceSheet({required this.filters});

  final OfferFilters filters;

  static const _ranges = <(String, int?, int?)>[
    ('Any price', null, null),
    ('Under ₦1,000', null, 100000),
    ('₦1,000 to ₦5,000', 100000, 500000),
    ('Over ₦5,000', 500000, null),
  ];

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final r in _ranges)
            ListTile(
              title: Text(r.$1),
              trailing:
                  filters.minPriceKobo == r.$2 && filters.maxPriceKobo == r.$3
                  ? const Icon(Icons.check_rounded)
                  : null,
              onTap: () => Navigator.of(context).pop((r.$2, r.$3)),
            ),
        ],
      ),
    );
  }
}

class _SortSheet extends StatelessWidget {
  const _SortSheet({required this.current});

  final OfferSort current;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final s in OfferSort.values)
            ListTile(
              title: Text(s.label),
              trailing: s == current ? const Icon(Icons.check_rounded) : null,
              onTap: () => Navigator.of(context).pop(s),
            ),
        ],
      ),
    );
  }
}
