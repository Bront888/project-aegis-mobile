import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_care_repository_impl.dart';
import '../../domain/entities/patient_care_update.dart';
import '../../domain/repositories/patient_care_repository.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

class PatientCarePage extends StatefulWidget {
  const PatientCarePage({
    super.key,
    this.repository,
  });

  final PatientCareRepository? repository;

  @override
  State<PatientCarePage> createState() => _PatientCarePageState();
}

class _PatientCarePageState extends State<PatientCarePage> {
  late final PatientCareRepository _repository;
  late Future<List<PatientCareUpdate>> _updatesFuture;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PatientCareRepositoryImpl(ApiClient());
    _updatesFuture = _repository.getUpdates();
  }

  void _reload() {
    setState(() {
      _updatesFuture = _repository.getUpdates();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Care & follow-up'),
        actions: [
          IconButton(
            onPressed: _reload,
            tooltip: 'Refresh care updates',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: FutureBuilder<List<PatientCareUpdate>>(
        future: _updatesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SkeletonList();
          }

          if (snapshot.hasError) {
            return _CareMessage(
              title: 'We couldn’t load your care updates',
              message: 'Check your connection and try again.',
              actionLabel: 'Try again',
              onAction: _reload,
            );
          }

          final updates = snapshot.data ?? const <PatientCareUpdate>[];
          if (updates.isEmpty) {
            return _CareMessage(
              icon: Icons.health_and_safety_outlined,
              title: 'Your care journey',
              message: 'Care plans, follow-ups, and health updates will appear here.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
            itemCount: updates.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final update = updates[index];
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_outlined,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              update.title,
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w800),
                            ),
                            const SizedBox(height: 6),
                            Text(update.message),
                            const SizedBox(height: 8),
                            Text(
                              _dateLabel(update.createdAt),
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  String _dateLabel(DateTime date) {
    final localDate = date.toLocal();
    return '${localDate.year}-${localDate.month.toString().padLeft(2, '0')}-${localDate.day.toString().padLeft(2, '0')}';
  }
}

class _CareMessage extends StatelessWidget {
  const _CareMessage({
    required this.title,
    required this.message,
    this.icon = Icons.cloud_off_outlined,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: theme.colorScheme.primary),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
