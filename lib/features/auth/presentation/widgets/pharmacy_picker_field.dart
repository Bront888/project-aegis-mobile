import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../patient/domain/entities/pharmacy.dart';
import '../../../patient/domain/repositories/patient_pharmacy_repository.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

/// Searchable pharmacy chooser that replaces typing a raw pharmacy ID.
///
/// Writes the chosen pharmacy's id to [controller] as text so the existing
/// registration payload keeps working.
class PharmacyPickerField extends StatefulWidget {
  const PharmacyPickerField({
    required this.controller,
    required this.repository,
    this.onSelected,
    this.enabled = true,
    super.key,
  });

  final TextEditingController controller;
  final PatientPharmacyRepository repository;
  final ValueChanged<Pharmacy>? onSelected;
  final bool enabled;

  @override
  State<PharmacyPickerField> createState() => _PharmacyPickerFieldState();
}

class _PharmacyPickerFieldState extends State<PharmacyPickerField> {
  Pharmacy? _selected;

  Future<void> _open(FormFieldState<String> field) async {
    final pharmacy = await showModalBottomSheet<Pharmacy>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _PharmacySheet(repository: widget.repository),
    );
    if (pharmacy == null || !mounted) return;
    widget.controller.text = pharmacy.id.toString();
    setState(() => _selected = pharmacy);
    field.didChange(widget.controller.text);
    widget.onSelected?.call(pharmacy);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final hasId = widget.controller.text.trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.lg),
      child: FormField<String>(
        initialValue: widget.controller.text,
        validator: (_) => widget.controller.text.trim().isEmpty
            ? 'Choose your pharmacy'
            : null,
        builder: (field) {
          final title =
              _selected?.name ??
              (hasId ? 'Pharmacy #${widget.controller.text.trim()}' : null);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(AppRadius.md),
                onTap: widget.enabled ? () => _open(field) : null,
                child: InputDecorator(
                  decoration: InputDecoration(
                    labelText: 'Pharmacy',
                    errorText: field.errorText,
                    prefixIcon: const Icon(Icons.local_pharmacy_outlined),
                    suffixIcon: const Icon(Icons.search_rounded),
                  ),
                  child: Text(
                    title ?? 'Search and choose your pharmacy',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: title == null
                          ? colors.onSurfaceVariant
                          : colors.onSurface,
                    ),
                  ),
                ),
              ),
              if (_selected != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 12),
                  child: Text(
                    _selected!.city,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PharmacySheet extends StatefulWidget {
  const _PharmacySheet({required this.repository});

  final PatientPharmacyRepository repository;

  @override
  State<_PharmacySheet> createState() => _PharmacySheetState();
}

class _PharmacySheetState extends State<_PharmacySheet> {
  late Future<List<Pharmacy>> _future;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _future = widget.repository.getPharmacies();
  }

  void _retry() {
    setState(() => _future = widget.repository.getPharmacies());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final height = MediaQuery.of(context).size.height * 0.7;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SizedBox(
        height: height,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: TextField(
                autofocus: false,
                onChanged: (value) =>
                    setState(() => _query = value.trim().toLowerCase()),
                decoration: const InputDecoration(
                  hintText: 'Search by pharmacy name or city',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
              ),
            ),
            Expanded(
              child: FutureBuilder<List<Pharmacy>>(
                future: _future,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const SkeletonList();
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('Could not load pharmacies.'),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _retry,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    );
                  }
                  final all = snapshot.data ?? const <Pharmacy>[];
                  final items = all
                      .where(
                        (p) =>
                            _query.isEmpty ||
                            p.name.toLowerCase().contains(_query) ||
                            p.city.toLowerCase().contains(_query),
                      )
                      .toList(growable: false);
                  if (items.isEmpty) {
                    return Center(
                      child: Text(
                        all.isEmpty
                            ? 'No pharmacies are registered yet.'
                            : 'No pharmacy matches "$_query".',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final pharmacy = items[index];
                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: AppTheme.osbrontBlue.withValues(
                            alpha: 0.1,
                          ),
                          child: const Icon(
                            Icons.local_pharmacy_outlined,
                            color: AppTheme.osbrontBlue,
                          ),
                        ),
                        title: Text(pharmacy.name),
                        subtitle: Text(pharmacy.city),
                        onTap: () => Navigator.of(context).pop(pharmacy),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
