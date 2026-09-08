import 'package:flutter/material.dart';

import '../../domain/repositories/patient_pharmacy_repository.dart';
import 'patient_pharmacy_selection_page.dart';

class MedicineSearchPage extends StatefulWidget {
  const MedicineSearchPage({super.key, this.pharmacyRepository});

  final PatientPharmacyRepository? pharmacyRepository;

  @override
  State<MedicineSearchPage> createState() => _MedicineSearchPageState();
}

class _MedicineSearchPageState extends State<MedicineSearchPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _continueToPharmacySelection() {
    final medicineName = _searchController.text.trim();
    if (medicineName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a medicine name first.')),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PatientPharmacySelectionPage(
          medicineName: medicineName,
          repository: widget.pharmacyRepository,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Find medicine')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'What medicine do you need?',
                style: theme.textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tell us what you need, then choose an available pharmacy.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _continueToPharmacySelection(),
                decoration: const InputDecoration(
                  hintText: 'Search medicines',
                  prefixIcon: Icon(Icons.search_outlined),
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _continueToPharmacySelection,
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('Continue'),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Medicine availability will be connected to the catalog in a later sprint.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
