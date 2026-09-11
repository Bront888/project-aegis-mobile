import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';

class AdminVerificationPage extends StatefulWidget {
  const AdminVerificationPage({super.key, this.apiClient});

  final ApiClient? apiClient;

  @override
  State<AdminVerificationPage> createState() => _AdminVerificationPageState();
}

class _AdminVerificationPageState extends State<AdminVerificationPage> {
  late final ApiClient _apiClient = widget.apiClient ?? ApiClient();
  int _tabIndex = 0;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _applications = const [];

  String get _role => _tabIndex == 0 ? 'pharmacists' : 'couriers';
  String get _roleLabel => _tabIndex == 0 ? 'Pharmacists' : 'Couriers';

  @override
  void initState() {
    super.initState();
    _loadApplications();
  }

  Future<void> _loadApplications() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _apiClient.dio.get('/admin/verifications/$_role');
      final data = response.data;
      if (data is! List) {
        throw const FormatException('Invalid verification response');
      }
      if (!mounted) return;
      setState(() {
        _applications = data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false);
        _loading = false;
      });
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = _errorMessage(error);
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  String _errorMessage(DioException error) {
    final detail = error.response?.data is Map
        ? error.response?.data['detail']
        : null;
    if (detail is String && detail.isNotEmpty) return detail;
    if (error.response?.statusCode == 403) return 'Admin permission is required.';
    return 'Unable to load verification applications.';
  }

  Future<void> _openApplication(Map<String, dynamic> application) async {
    final userId = application['user_id'];
    if (userId is! int) return;

    try {
      final response = await _apiClient.dio.get('/admin/verifications/$_role/$userId');
      if (!mounted) return;
      final detail = Map<String, dynamic>.from(response.data as Map);
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AdminVerificationDetailPage(
            role: _role,
            roleLabel: _role == 'pharmacists' ? 'Pharmacist' : 'Courier',
            detail: detail,
            apiClient: _apiClient,
          ),
        ),
      );
      if (mounted) await _loadApplications();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_errorMessage(error))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.45),
      appBar: AppBar(
        title: const Text('Professional Verification'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: _loading ? null : _loadApplications,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, label: Text('Pharmacists'), icon: Icon(Icons.medication_outlined)),
                ButtonSegment(value: 1, label: Text('Couriers'), icon: Icon(Icons.local_shipping_outlined)),
              ],
              selected: {_tabIndex},
              onSelectionChanged: (selection) {
                setState(() => _tabIndex = selection.first);
                _loadApplications();
              },
            ),
          ),
          Expanded(child: _buildBody(theme, colors)),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, ColorScheme colors) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.shield_outlined, size: 48, color: colors.primary),
              const SizedBox(height: 16),
              Text(_error!, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge),
              const SizedBox(height: 18),
              OutlinedButton.icon(
                onPressed: _loadApplications,
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadApplications,
<<<<<<< HEAD
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        itemCount: _applications.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final application = _applications[index];
          return _ApplicationTile(
            application: application,
            role: _role,
            onTap: () => _openApplication(application),
          );
        },
      ),
=======
      child: _applications.isEmpty
          ? ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(28, 72, 28, 28),
              children: [
                Icon(Icons.verified_outlined, size: 52, color: colors.primary),
                const SizedBox(height: 16),
                Text('No pending $_roleLabel', textAlign: TextAlign.center, style: theme.textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(
                  'New professional applications will appear here when they are ready for review.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              itemCount: _applications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final application = _applications[index];
                return _ApplicationTile(
                  application: application,
                  role: _role,
                  onTap: () => _openApplication(application),
                );
              },
            ),
>>>>>>> refs/remotes/origin/ci/firebase-field-testing
    );
  }
}

class _ApplicationTile extends StatelessWidget {
  const _ApplicationTile({required this.application, required this.role, required this.onTap});

  final Map<String, dynamic> application;
  final String role;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = application['full_name'] as String? ?? 'Unnamed applicant';
    final secondary = role == 'pharmacists'
        ? application['professional_position'] as String? ?? 'Pharmacist'
        : application['vehicle_type'] as String? ?? 'Courier';
    final coverage = role == 'pharmacists'
        ? 'Pharmacy #${application['pharmacy_id']}'
        : application['delivery_coverage_area'] as String? ?? 'Coverage not provided';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: colors.primary.withValues(alpha: 0.10),
                backgroundImage: application['profile_picture'] is String
                    ? NetworkImage(application['profile_picture'] as String)
                    : null,
                child: application['profile_picture'] is String
                    ? null
                    : Icon(Icons.person_outline, color: colors.primary),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 4),
                    Text(secondary, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 3),
                    Text(coverage, style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                  ],
                ),
              ),
              _PendingPill(),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}

class _PendingPill extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: colors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        'Pending',
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: colors.primary,
              fontWeight: FontWeight.w700,
            ),
      ),
    );
  }
}

class AdminVerificationDetailPage extends StatefulWidget {
  const AdminVerificationDetailPage({
    required this.role,
    required this.roleLabel,
    required this.detail,
    required this.apiClient,
    super.key,
  });

  final String role;
  final String roleLabel;
  final Map<String, dynamic> detail;
  final ApiClient apiClient;

  @override
  State<AdminVerificationDetailPage> createState() => _AdminVerificationDetailPageState();
}

class _AdminVerificationDetailPageState extends State<AdminVerificationDetailPage> {
  bool _working = false;
  bool _historyLoading = true;
  String? _historyError;
  List<Map<String, dynamic>> _history = const [];

  int get _userId => widget.detail['user_id'] as int;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    try {
      final response = await widget.apiClient.dio.get('/admin/verifications/${widget.role}/$_userId/history');
      final data = response.data;
      if (data is! List) throw const FormatException('Invalid verification history response');
      if (!mounted) return;
      setState(() {
        _history = data.whereType<Map>().map((item) => Map<String, dynamic>.from(item)).toList(growable: false);
        _historyLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _historyLoading = false;
        _historyError = 'Verification history is unavailable.';
      });
    }
  }

  Future<void> _approve() async => _decide('approve');

  Future<void> _reject() async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Reject ${widget.roleLabel.toLowerCase()}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 3,
          maxLines: 5,
          decoration: const InputDecoration(
            labelText: 'Rejection reason',
            hintText: 'Explain what needs to be corrected or could not be verified.',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Reject')),
        ],
      ),
    );
    controller.dispose();
    if (reason == null || reason.isEmpty) return;
    await _decide('reject', rejectionReason: reason);
  }

  Future<void> _decide(String action, {String? rejectionReason}) async {
    setState(() => _working = true);
    try {
      final path = '/admin/verifications/${widget.role}/$_userId/$action';
      final response = action == 'reject'
          ? await widget.apiClient.dio.post(path, data: {'rejection_reason': rejectionReason})
          : await widget.apiClient.dio.post(path);
      if (!mounted) return;
      setState(() => _working = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${widget.roleLabel} ${action}d successfully.')),
      );
      Navigator.of(context).pop(response.data);
    } on DioException catch (error) {
      if (!mounted) return;
      setState(() => _working = false);
      final detail = error.response?.data is Map ? error.response?.data['detail'] : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(detail is String ? detail : 'Verification decision failed.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = widget.detail['verification_status'] as String? ?? 'pending';
    final pending = status == 'pending';

    return Scaffold(
      appBar: AppBar(title: Text('${widget.roleLabel} Review')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          _StatusBanner(status: status),
          const SizedBox(height: 18),
          _Section(title: 'Applicant', children: [
            _InfoRow(label: 'Full name', value: widget.detail['full_name']),
            _InfoRow(label: 'Email', value: widget.detail['email']),
            _InfoRow(label: 'Phone', value: widget.detail['phone_number']),
            _InfoRow(label: 'Date of birth', value: widget.detail['date_of_birth']),
            _InfoRow(label: 'Address', value: widget.detail['residential_address']),
          ]),
          const SizedBox(height: 14),
          _Section(
            title: widget.role == 'pharmacists' ? 'Professional credentials' : 'Courier credentials',
            children: widget.role == 'pharmacists' ? _pharmacistFields() : _courierFields(),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Documents',
            children: widget.role == 'pharmacists'
                ? _documentFields(['professional_document', 'government_id_document'])
                : _documentFields(['profile_document', 'government_id_document', 'driver_license_document']),
          ),
          const SizedBox(height: 14),
          _Section(title: 'Emergency contact', children: [
            _InfoRow(label: 'Name', value: widget.detail['emergency_contact_name']),
            _InfoRow(label: 'Relationship', value: widget.detail['emergency_contact_relationship']),
            _InfoRow(label: 'Phone', value: widget.detail['emergency_contact_phone']),
          ]),
          const SizedBox(height: 14),
          _HistorySection(
            loading: _historyLoading,
            error: _historyError,
            history: _history,
          ),
          const SizedBox(height: 24),
          if (pending)
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _working ? null : _reject,
                    icon: const Icon(Icons.close_rounded),
                    label: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _working ? null : _approve,
                    icon: _working
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.verified_outlined),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  List<Widget> _pharmacistFields() => [
        _InfoRow(label: 'PCN number', value: widget.detail['pcn_number']),
        _InfoRow(label: 'License number', value: widget.detail['license_number']),
        _InfoRow(label: 'License expiry', value: widget.detail['license_expiry_date']),
        _InfoRow(label: 'Position', value: widget.detail['professional_position']),
        _InfoRow(label: 'Pharmacy ID', value: widget.detail['pharmacy_id']),
        _InfoRow(label: 'Government ID type', value: widget.detail['government_id_type']),
        _InfoRow(label: 'Government ID number', value: widget.detail['government_id_number']),
      ];

  List<Widget> _courierFields() => [
        _InfoRow(label: 'Vehicle type', value: widget.detail['vehicle_type']),
        _InfoRow(label: 'Vehicle registration', value: widget.detail['vehicle_registration_number']),
        _InfoRow(label: 'Driver license number', value: widget.detail['driver_license_number']),
        _InfoRow(label: 'Driver license expiry', value: widget.detail['driver_license_expiry_date']),
        _InfoRow(label: 'Coverage area', value: widget.detail['delivery_coverage_area']),
        _InfoRow(label: 'Government ID type', value: widget.detail['government_id_type']),
        _InfoRow(label: 'Government ID number', value: widget.detail['government_id_number']),
      ];

  List<Widget> _documentFields(List<String> keys) => keys.map((key) {
        final value = widget.detail[key];
        return _InfoRow(label: _labelFor(key), value: value);
      }).toList();

  String _labelFor(String key) => key
      .split('_')
      .map((part) => part.isEmpty ? part : '${part[0].toUpperCase()}${part.substring(1)}')
      .join(' ');
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({required this.loading, required this.error, required this.history});

  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> history;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 18),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (error != null) {
      return _Section(title: 'Verification history', children: [
        _InfoRow(label: 'Status', value: error),
      ]);
    }
    if (history.isEmpty) {
      return _Section(title: 'Verification history', children: const [
        _InfoRow(label: 'History', value: 'No verification decisions recorded yet.'),
      ]);
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 12),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Verification history', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 10),
          ...history.map((item) => _HistoryEntry(item: item)),
        ],
      ),
    );
  }
}

class _HistoryEntry extends StatelessWidget {
  const _HistoryEntry({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final previous = item['previous_status']?.toString() ?? '—';
    final next = item['new_status']?.toString() ?? '—';
    final actor = item['performed_by']?.toString() ?? '—';
    final created = item['created_at']?.toString() ?? '—';
    final reason = item['rejection_reason']?.toString();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.history_rounded, size: 20, color: colors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('$previous → $next', style: const TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 3),
                Text('Admin #$actor • $created', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                if (reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('Reason: $reason', style: Theme.of(context).textTheme.bodySmall),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusBanner extends StatelessWidget {
  const _StatusBanner({required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isVerified = status == 'verified';
    final isRejected = status == 'rejected';
    final icon = isVerified
        ? Icons.verified_rounded
        : isRejected
            ? Icons.cancel_outlined
            : Icons.pending_outlined;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Icon(icon, color: isVerified ? Colors.green : isRejected ? Colors.red : colors.primary),
          const SizedBox(width: 12),
          Text(status.toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800, letterSpacing: 0.6)),
        ],
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 15, 16, 8),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...children,
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final dynamic value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final text = value?.toString().trim();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 138,
            child: Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
          ),
          Expanded(child: Text(text == null || text.isEmpty ? '—' : text)),
        ],
      ),
    );
  }
}
