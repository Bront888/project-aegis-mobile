import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/network/api_client.dart';
import '../../../../app/presentation/widgets/skeleton.dart';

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
    if (error.response?.statusCode == 403)
      return 'Admin permission is required.';
    return 'Unable to load verification applications.';
  }

  Future<void> _openApplication(Map<String, dynamic> application) async {
    final userId = application['user_id'];
    if (userId is! int) return;

    try {
      final response = await _apiClient.dio.get(
        '/admin/verifications/$_role/$userId',
      );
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
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.42),
      appBar: AppBar(
        title: const Text('Verification Workspace'),
        actions: [
          IconButton(
            tooltip: 'Refresh applications',
            onPressed: _loading ? null : _loadApplications,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          _WorkspaceHeader(
            roleLabel: _roleLabel,
            applicationCount: _applications.length,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
            child: _RoleSwitcher(
              selectedIndex: _tabIndex,
              onChanged: (index) {
                setState(() => _tabIndex = index);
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
    if (_loading) {
      return const SkeletonList();
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: colors.primary.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.shield_outlined,
                  size: 34,
                  color: colors.primary,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Verification queue unavailable',
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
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

    if (_applications.isEmpty) {
      return RefreshIndicator(
        onRefresh: _loadApplications,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(28, 64, 28, 28),
          children: [
            Container(
              width: 72,
              height: 72,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: colors.primary.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.verified_outlined,
                size: 34,
                color: colors.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Queue is clear',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              'No pending ${_roleLabel.toLowerCase()} applications require review right now.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadApplications,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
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
    );
  }
}

class _WorkspaceHeader extends StatelessWidget {
  const _WorkspaceHeader({
    required this.roleLabel,
    required this.applicationCount,
  });

  final String roleLabel;
  final int applicationCount;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary,
            colors.primary.withValues(alpha: 0.88),
            colors.secondary.withValues(alpha: 0.82),
          ],
        ),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: Colors.white.withValues(alpha: 0.20)),
            ),
            child: const Icon(
              Icons.fact_check_outlined,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Professional review',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Review ${roleLabel.toLowerCase()} applications and protect the OSBRONT network.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.86),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            constraints: const BoxConstraints(minWidth: 48),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Column(
              children: [
                Text(
                  '$applicationCount',
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  'pending',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleSwitcher extends StatelessWidget {
  const _RoleSwitcher({required this.selectedIndex, required this.onChanged});

  final int selectedIndex;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      height: 54,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Row(
        children: [
          Expanded(
            child: _RoleOption(
              label: 'Pharmacists',
              icon: Icons.medication_outlined,
              selected: selectedIndex == 0,
              onTap: () => onChanged(0),
            ),
          ),
          Expanded(
            child: _RoleOption(
              label: 'Couriers',
              icon: Icons.local_shipping_outlined,
              selected: selectedIndex == 1,
              onTap: () => onChanged(1),
            ),
          ),
        ],
      ),
    );
  }
}

class _RoleOption extends StatelessWidget {
  const _RoleOption({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final foreground = selected ? colors.primary : colors.onSurfaceVariant;

    return Material(
      color: selected
          ? colors.primary.withValues(alpha: 0.09)
          : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: selected ? null : onTap,
        borderRadius: BorderRadius.circular(12),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 19, color: foreground),
            const SizedBox(width: 8),
            Text(
              label,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: foreground,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ApplicationTile extends StatelessWidget {
  const _ApplicationTile({
    required this.application,
    required this.role,
    required this.onTap,
  });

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
        : application['delivery_coverage_area'] as String? ??
              'Coverage not provided';

    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
          child: Row(
            children: [
              _ApplicantAvatar(application: application),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        const _PendingPill(),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(secondary, style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Icon(
                          role == 'pharmacists'
                              ? Icons.local_pharmacy_outlined
                              : Icons.route_outlined,
                          size: 15,
                          color: colors.onSurfaceVariant,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            coverage,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(Icons.chevron_right_rounded, color: colors.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}

class _ApplicantAvatar extends StatelessWidget {
  const _ApplicantAvatar({required this.application});

  final Map<String, dynamic> application;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final picture = application['profile_picture'];

    return CircleAvatar(
      radius: 25,
      backgroundColor: colors.primary.withValues(alpha: 0.10),
      backgroundImage: picture is String ? NetworkImage(picture) : null,
      child: picture is String
          ? null
          : Icon(Icons.person_outline_rounded, color: colors.primary),
    );
  }
}

class _PendingPill extends StatelessWidget {
  const _PendingPill();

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
          fontWeight: FontWeight.w800,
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
  State<AdminVerificationDetailPage> createState() =>
      _AdminVerificationDetailPageState();
}

class _AdminVerificationDetailPageState
    extends State<AdminVerificationDetailPage> {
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
      final response = await widget.apiClient.dio.get(
        '/admin/verifications/${widget.role}/$_userId/history',
      );
      final data = response.data;
      if (data is! List)
        throw const FormatException('Invalid verification history response');
      if (!mounted) return;
      setState(() {
        _history = data
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(growable: false);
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
            hintText:
                'Explain what needs to be corrected or could not be verified.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Reject'),
          ),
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
          ? await widget.apiClient.dio.post(
              path,
              data: {'rejection_reason': rejectionReason},
            )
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
      final detail = error.response?.data is Map
          ? error.response?.data['detail']
          : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            detail is String ? detail : 'Verification decision failed.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final status = widget.detail['verification_status'] as String? ?? 'pending';
    final pending = status == 'pending';

    return Scaffold(
      appBar: AppBar(title: Text('${widget.roleLabel} Review')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 32),
        children: [
          _ReviewHeader(
            detail: widget.detail,
            roleLabel: widget.roleLabel,
            status: status,
          ),
          const SizedBox(height: 18),
          _Section(
            title: 'Applicant',
            children: [
              _InfoRow(label: 'Full name', value: widget.detail['full_name']),
              _InfoRow(label: 'Email', value: widget.detail['email']),
              _InfoRow(label: 'Phone', value: widget.detail['phone_number']),
              _InfoRow(
                label: 'Date of birth',
                value: widget.detail['date_of_birth'],
              ),
              _InfoRow(
                label: 'Address',
                value: widget.detail['residential_address'],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _Section(
            title: widget.role == 'pharmacists'
                ? 'Professional credentials'
                : 'Courier credentials',
            children: widget.role == 'pharmacists'
                ? _pharmacistFields()
                : _courierFields(),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Documents',
            children: widget.role == 'pharmacists'
                ? _documentFields([
                    'professional_document',
                    'government_id_document',
                  ])
                : _documentFields([
                    'profile_document',
                    'government_id_document',
                    'driver_license_document',
                  ]),
          ),
          const SizedBox(height: 14),
          _Section(
            title: 'Emergency contact',
            children: [
              _InfoRow(
                label: 'Name',
                value: widget.detail['emergency_contact_name'],
              ),
              _InfoRow(
                label: 'Relationship',
                value: widget.detail['emergency_contact_relationship'],
              ),
              _InfoRow(
                label: 'Phone',
                value: widget.detail['emergency_contact_phone'],
              ),
            ],
          ),
          const SizedBox(height: 14),
          _HistorySection(
            loading: _historyLoading,
            error: _historyError,
            history: _history,
          ),
          if (pending) ...[
            const SizedBox(height: 24),
            Text('Decision', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 4),
            Text(
              'Confirm the application only after the submitted identity and professional documents have been reviewed.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Theme.of(context).colorScheme.error,
                      side: BorderSide(
                        color: Theme.of(
                          context,
                        ).colorScheme.error.withValues(alpha: 0.45),
                      ),
                    ),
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
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.verified_outlined),
                    label: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _pharmacistFields() => [
    _InfoRow(label: 'PCN number', value: widget.detail['pcn_number']),
    _InfoRow(label: 'License number', value: widget.detail['license_number']),
    _InfoRow(
      label: 'License expiry',
      value: widget.detail['license_expiry_date'],
    ),
    _InfoRow(label: 'Position', value: widget.detail['professional_position']),
    _InfoRow(label: 'Pharmacy ID', value: widget.detail['pharmacy_id']),
    _InfoRow(
      label: 'Government ID type',
      value: widget.detail['government_id_type'],
    ),
    _InfoRow(
      label: 'Government ID number',
      value: widget.detail['government_id_number'],
    ),
  ];

  List<Widget> _courierFields() => [
    _InfoRow(label: 'Vehicle type', value: widget.detail['vehicle_type']),
    _InfoRow(
      label: 'Vehicle registration',
      value: widget.detail['vehicle_registration_number'],
    ),
    _InfoRow(
      label: 'Driver license number',
      value: widget.detail['driver_license_number'],
    ),
    _InfoRow(
      label: 'Driver license expiry',
      value: widget.detail['driver_license_expiry_date'],
    ),
    _InfoRow(
      label: 'Coverage area',
      value: widget.detail['delivery_coverage_area'],
    ),
    _InfoRow(
      label: 'Government ID type',
      value: widget.detail['government_id_type'],
    ),
    _InfoRow(
      label: 'Government ID number',
      value: widget.detail['government_id_number'],
    ),
  ];

  List<Widget> _documentFields(List<String> keys) => keys.map((key) {
    final value = widget.detail[key];
    return _InfoRow(label: _labelFor(key), value: value);
  }).toList();

  String _labelFor(String key) => key
      .split('_')
      .map(
        (part) => part.isEmpty
            ? part
            : '${part[0].toUpperCase()}${part.substring(1)}',
      )
      .join(' ');
}

class _ReviewHeader extends StatelessWidget {
  const _ReviewHeader({
    required this.detail,
    required this.roleLabel,
    required this.status,
  });

  final Map<String, dynamic> detail;
  final String roleLabel;
  final String status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final name = detail['full_name'] as String? ?? 'Unnamed applicant';
    final picture = detail['profile_picture'];

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [colors.primary, colors.primary.withValues(alpha: 0.88)],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 31,
            backgroundColor: Colors.white.withValues(alpha: 0.16),
            backgroundImage: picture is String ? NetworkImage(picture) : null,
            child: picture is String
                ? null
                : const Icon(
                    Icons.person_outline_rounded,
                    color: Colors.white,
                    size: 29,
                  ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  roleLabel,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: Colors.white.withValues(alpha: 0.82),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          _StatusPill(status: status, compact: true),
        ],
      ),
    );
  }
}

class _HistorySection extends StatelessWidget {
  const _HistorySection({
    required this.loading,
    required this.error,
    required this.history,
  });

  final bool loading;
  final String? error;
  final List<Map<String, dynamic>> history;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const _Section(
        title: 'Verification history',
        children: [
          Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: SkeletonRows(count: 2),
          ),
        ],
      );
    }
    if (error != null) {
      return _Section(
        title: 'Verification history',
        children: [_InfoRow(label: 'Status', value: error)],
      );
    }
    if (history.isEmpty) {
      return const _Section(
        title: 'Verification history',
        children: [
          _InfoRow(
            label: 'History',
            value: 'No verification decisions recorded yet.',
          ),
        ],
      );
    }

    return _Section(
      title: 'Verification history',
      children: history.map((item) => _HistoryEntry(item: item)).toList(),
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
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.history_rounded, size: 17, color: colors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$previous → $next',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 3),
                Text(
                  'Admin #$actor • $created',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                if (reason != null && reason.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Reason: $reason',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.status, this.compact = false});

  final String status;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final normalized = status.toLowerCase();
    final isVerified = normalized == 'verified';
    final isRejected = normalized == 'rejected';
    final color = isVerified
        ? colors.secondary
        : isRejected
        ? colors.error
        : colors.primary;
    final label = normalized.isEmpty
        ? 'Pending'
        : '${normalized[0].toUpperCase()}${normalized.substring(1)}';

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 9 : 10,
        vertical: compact ? 6 : 7,
      ),
      decoration: BoxDecoration(
        color: compact
            ? Colors.white.withValues(alpha: 0.15)
            : color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(999),
        border: compact
            ? Border.all(color: Colors.white.withValues(alpha: 0.18))
            : null,
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: compact ? Colors.white : color,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

// class _StatusBanner extends StatelessWidget {
//   const _StatusBanner({required this.status});

//   final String status;

//   @override
//   Widget build(BuildContext context) {
//     final colors = Theme.of(context).colorScheme;
//     final normalized = status.toLowerCase();
//     final isVerified = normalized == 'verified';
//     final isRejected = normalized == 'rejected';
//     final color = isVerified ? colors.secondary : isRejected ? colors.error : colors.primary;
//     final icon = isVerified
//         ? Icons.verified_rounded
//         : isRejected
//             ? Icons.cancel_outlined
//             : Icons.pending_outlined;

//     return Container(
//       padding: const EdgeInsets.all(16),
//       decoration: BoxDecoration(
//         color: color.withValues(alpha: 0.07),
//         borderRadius: BorderRadius.circular(16),
//         border: Border.all(color: color.withValues(alpha: 0.18)),
//       ),
//       child: Row(
//         children: [
//           Container(
//             width: 38,
//             height: 38,
//             alignment: Alignment.center,
//             decoration: BoxDecoration(color: color.withValues(alpha: 0.10), shape: BoxShape.circle),
//             child: Icon(icon, color: color, size: 21),
//           ),
//           const SizedBox(width: 12),
//           Expanded(
//             child: Column(
//               crossAxisAlignment: CrossAxisAlignment.start,
//               children: [
//                 Text('Current verification status', style: Theme.of(context).textTheme.bodySmall),
//                 const SizedBox(height: 2),
//                 _StatusPill(status: status),
//               ],
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }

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
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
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
            child: Text(
              label,
              style: Theme.of(
                context,
              ).textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
            ),
          ),
          Expanded(child: Text(text == null || text.isEmpty ? '—' : text)),
        ],
      ),
    );
  }
}
