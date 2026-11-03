import 'package:flutter/material.dart';

import '../../../../app/presentation/widgets/osbront_entrance.dart';
import '../../../../app/presentation/widgets/skeleton.dart';
import '../../../../app/presentation/widgets/state_views.dart';
import '../../../../app/theme/app_tokens.dart';
import '../../../../core/live/live_poller.dart';
import '../../../../core/network/api_client.dart';
import '../../data/repositories/patient_care_repository_impl.dart';
import '../../domain/entities/patient_care_update.dart';
import '../../domain/repositories/patient_care_repository.dart';

/// Care plans, follow-ups and health updates. Checks for new ones now and
/// then while it is open.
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
  late final LivePoller<List<PatientCareUpdate>> _poller;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? PatientCareRepositoryImpl(ApiClient());
    _poller = LivePoller<List<PatientCareUpdate>>(
      fetch: _repository.getUpdates,
      interval: const Duration(seconds: 60),
    )..start();
  }

  @override
  void dispose() {
    _poller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Care & follow-up'),
        actions: [
          IconButton(
            onPressed: _poller.refresh,
            tooltip: 'Refresh care updates',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: _poller,
        builder: (context, _) {
          if (_poller.isInitialLoading) {
            return const SkeletonWithWakeHint(child: SkeletonList());
          }

          if (_poller.hasBlockingError) {
            return ErrorState(
              title: 'We couldn’t load your care updates',
              onRetry: _poller.retry,
            );
          }

          final updates = _poller.data ?? const <PatientCareUpdate>[];
          if (updates.isEmpty) {
            return const EmptyState(
              icon: Icons.health_and_safety_outlined,
              title: 'Your care journey',
              message: 'Care plans, follow-ups, and health updates will appear here.',
            );
          }

          return RefreshIndicator(
            onRefresh: _poller.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
              children: [
                if (_poller.isStale) const StaleBanner(),
                for (var i = 0; i < updates.length; i++) ...[
                  OsbrontEntrance(
                    delay: Duration(milliseconds: 40 * i.clamp(0, 8)),
                    child: _UpdateCard(update: updates[i]),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.update});

  final PatientCareUpdate update;

  static String _dateLabel(DateTime date) {
    final localDate = date.toLocal();
    return '${localDate.year}-${localDate.month.toString().padLeft(2, '0')}-${localDate.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.health_and_safety_outlined, color: theme.colorScheme.primary),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    update.title,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  Text(update.message),
                  const SizedBox(height: 8),
                  Text(
                    _dateLabel(update.createdAt),
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
