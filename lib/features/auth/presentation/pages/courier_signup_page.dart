import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_flags.dart';
import '../../../location/domain/location.dart';
import '../../../location/presentation/pages/location_picker_page.dart';
import '../../../location/presentation/widgets/location_field.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/signup_draft_store.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/document_upload_repository.dart';
import '../live_document_uploads.dart';
import '../widgets/document_upload_field.dart';
import '../widgets/signup_navigation.dart';
import '../widgets/signup_progress_indicator.dart';
import '../widgets/signup_step.dart';
import '../widgets/signup_trust_note.dart';

class CourierSignupPage extends StatefulWidget {
  const CourierSignupPage({
    this.uploads,
    this.location,
    this.townRequests,
    this.placeIds = AppFlags.townIds,
    super.key,
  });

  /// Defaults to real uploads. Tests and demos pass a mock here.
  final DocumentUploadRepository? uploads;

  /// State → LGA → Town lists and the admin request path (contract update
  /// #10). Shown only when [placeIds] is true (`OSBRONT_TOWN_IDS`).
  final LocationRepository? location;
  final TownRequestRepository? townRequests;
  final bool placeIds;

  @override
  State<CourierSignupPage> createState() => _CourierSignupPageState();
}

class _CourierSignupPageState extends State<CourierSignupPage> {
  static const _stepTitles = [
    'Personal Details',
    'National Identity / KYC',
    'Vehicle Details',
    'Supporting Documents',
    'Review & Submit',
  ];

  final _controllers = <String, TextEditingController>{};
  final _stepKeys = List.generate(4, (_) => GlobalKey<FormState>());
  static const _draftRole = 'courier';
  static const _placeIdKeys = {'state_id', 'lga_id', 'town_id'};
  static const _neverSaved = {'password', 'confirm_password'};

  late final AuthRepository _authRepository;
  late final DocumentUploadRepository _uploads =
      widget.uploads ?? liveDocumentUploads();
  final SignupDraftStore _draftStore = SignupDraftStore();
  int _currentStep = 0;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  TextEditingController _controller(String key) =>
      _controllers.putIfAbsent(key, TextEditingController.new);

  @override
  void initState() {
    super.initState();
    _authRepository = AuthRepositoryImpl(ApiClient(), SecureStorage());
    _restoreDraft();
  }

  Future<void> _restoreDraft() async {
    final draft = await _draftStore.load(_draftRole);
    if (draft == null || !mounted) return;
    final hasContent = draft.values.values.any((v) => v.trim().isNotEmpty);
    if (!hasContent) return;
    setState(() {
      draft.values.forEach((key, value) {
        if (!_neverSaved.contains(key)) _controller(key).text = value;
      });
      // Passwords are never saved, so resume on the first step, which asks
      // for one.
      _currentStep = 0;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Welcome back. We saved your details. Choose a password to continue.'),
      ),
    );
  }

  Future<void> _saveDraft() => _draftStore.save(
        _draftRole,
        SignupDraft(
          step: _currentStep,
          values: {
            for (final entry in _controllers.entries)
              if (!_neverSaved.contains(entry.key) &&
                  entry.value.text.trim().isNotEmpty)
                entry.key: entry.value.text.trim(),
          },
        ),
      );

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  bool _hasValue(String key) => _controller(key).text.trim().isNotEmpty;

  Future<void> _next() async {
    if (_isLoading) return;
    if (_currentStep < _stepTitles.length - 1) {
      final form = _stepKeys[_currentStep].currentState;
      if (form == null || !form.validate()) return;
      FocusScope.of(context).unfocus();
      setState(() => _currentStep++);
      _saveDraft();
      return;
    }
    await _submit();
  }

  void _back() {
    if (_isLoading) return;
    if (_currentStep == 0) {
      Navigator.of(context).pop();
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _currentStep--);
    _saveDraft();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    final data = <String, dynamic>{};
    for (final entry in _controllers.entries) {
      final value = entry.value.text.trim();
      if (_placeIdKeys.contains(entry.key)) {
        data[entry.key] = int.tryParse(value);
      } else if (entry.key != 'confirm_password' &&
          entry.key != 'location_label') {
        data[entry.key] = value.isEmpty ? null : value;
      }
    }

    try {
      await _authRepository.registerCourier(data: data);
      await _draftStore.clear(_draftRole);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Application submitted'),
          content: const Text(
            'Your courier account has been created and submitted for verification. You can sign in once the account is ready.',
          ),
          actions: [
            FilledButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Continue'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_apiErrorMessage(error))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to submit the application. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _apiErrorMessage(DioException error) {
    final statusCode = error.response?.statusCode;
    final responseData = error.response?.data;
    if (statusCode == 409) return 'These account or identity details are already registered.';
    if (statusCode != null && statusCode >= 500) {
      return 'The service is temporarily unavailable. Please try again.';
    }
    if (responseData is Map<String, dynamic>) {
      final detail = responseData['detail'];
      if (detail is String && detail.isNotEmpty) return detail;
      if (detail is List) {
        final messages = detail.map((item) {
          if (item is Map<String, dynamic>) {
            final location = item['loc'];
            final message = item['msg'];
            if (message is String) {
              if (location is List && location.isNotEmpty) {
                return '${location.last}: $message';
              }
              return message;
            }
          }
          return item.toString();
        }).join('; ');
        if (messages.isNotEmpty) return messages;
      }
    }
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Unable to reach OSBRONT. Check your connection and try again.';
    }
    return 'Unable to submit the application. Please try again.';
  }

  Widget _field(
    String key, {
    String? label,
    String? hint,
    bool required = true,
    TextInputType keyboardType = TextInputType.text,
    bool password = false,
    bool confirmPassword = false,
    int maxLines = 1,
  }) {
    final controller = _controller(key);
    final obscure = password
        ? _obscurePassword
        : confirmPassword
            ? _obscureConfirmPassword
            : false;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextFormField(
        controller: controller,
        obscureText: obscure,
        keyboardType: maxLines > 1 ? TextInputType.multiline : keyboardType,
        textInputAction: maxLines > 1 ? TextInputAction.newline : TextInputAction.next,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label ?? _label(key),
          hintText: hint,
          prefixIcon: Icon(_icon(key)),
          suffixIcon: password || confirmPassword
              ? IconButton(
                  tooltip: obscure ? 'Show password' : 'Hide password',
                  onPressed: _isLoading
                      ? null
                      : () => setState(() {
                            if (password) {
                              _obscurePassword = !_obscurePassword;
                            } else {
                              _obscureConfirmPassword = !_obscureConfirmPassword;
                            }
                          }),
                  icon: Icon(
                    obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                  ),
                )
              : null,
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (required && text.isEmpty) return 'Enter ${_label(key).toLowerCase()}';
          if (key == 'email' && text.isNotEmpty && !text.contains('@')) {
            return 'Enter a valid email address';
          }
          if (key == 'password' && text.length < 8) return 'Use at least 8 characters';
          if (key == 'confirm_password' && text != _controller('password').text) {
            return 'Passwords do not match';
          }
          if ((key == 'date_of_birth' || key == 'driver_license_expiry_date') &&
              text.isNotEmpty &&
              !RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(text)) {
            return 'Use YYYY-MM-DD';
          }
          return null;
        },
      ),
    );
  }

  String _label(String key) => switch (key) {
        'full_name' => 'Full name',
        'email' => 'Email address',
        'phone_number' => 'Phone number',
        'password' => 'Password',
        'confirm_password' => 'Confirm password',
        'date_of_birth' => 'Date of birth',
        'residential_address' => 'Residential address',
        'profile_picture' => 'Profile picture reference',
        'government_id_type' => 'Government ID type',
        'government_id_number' => 'Government ID number',
        'government_id_document' => 'Government ID document reference',
        'vehicle_type' => 'Vehicle type',
        'vehicle_registration_number' => 'Vehicle registration number',
        'driver_license_number' => 'Driver license number',
        'driver_license_expiry_date' => 'Driver license expiry date',
        'driver_license_document' => 'Driver license document reference',
        'delivery_coverage_area' => 'Delivery coverage area',
        'profile_document' => 'Profile document reference',
        'emergency_contact_name' => 'Emergency contact name',
        'emergency_contact_relationship' => 'Emergency contact relationship',
        'emergency_contact_phone' => 'Emergency contact phone',
        _ => key,
      };

  IconData _icon(String key) => switch (key) {
        'full_name' => Icons.person_outline,
        'email' => Icons.email_outlined,
        'phone_number' || 'emergency_contact_phone' => Icons.phone_outlined,
        'password' || 'confirm_password' => Icons.lock_outline,
        'date_of_birth' => Icons.calendar_today_outlined,
        'residential_address' => Icons.home_outlined,
        'government_id_type' || 'government_id_number' || 'government_id_document' => Icons.verified_user_outlined,
        'vehicle_type' => Icons.directions_car_outlined,
        'vehicle_registration_number' => Icons.confirmation_number_outlined,
        'driver_license_number' || 'driver_license_expiry_date' || 'driver_license_document' => Icons.badge_outlined,
        'delivery_coverage_area' => Icons.location_on_outlined,
        'profile_picture' => Icons.account_circle_outlined,
        'profile_document' => Icons.description_outlined,
        'emergency_contact_name' || 'emergency_contact_relationship' => Icons.contact_emergency_outlined,
        _ => Icons.description_outlined,
      };

  /// State → LGA → Town (contract update #10). The ids go in the payload; the
  /// label is only for showing. "Town not listed" sends a request to admins.
  Widget _locationField() => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: LocationField(
          stateId: _controller('state_id'),
          lgaId: _controller('lga_id'),
          townId: _controller('town_id'),
          label: _controller('location_label'),
          repository: widget.location ?? defaultLocationRepository(),
          mode: NotListedMode.partner,
          requests: widget.townRequests ?? defaultTownRequestRepository(),
          title: 'Where do you ride?',
          enabled: !_isLoading,
        ),
      );


  Widget _personalStep() => Form(
        key: _stepKeys[0],
        child: SignupStep(
          title: 'Personal Details',
          description: 'Tell us who you are and how OSBRONT can reach you.',
          child: Column(
            children: [
              _field('full_name'),
              _field('email', keyboardType: TextInputType.emailAddress),
              _field('phone_number', keyboardType: TextInputType.phone),
              _field('date_of_birth', hint: 'YYYY-MM-DD'),
              _field('residential_address', maxLines: 3),
              if (widget.placeIds) _locationField(),
              DocumentUploadField(
                controller: _controller('profile_picture'),
                label: 'Profile photo',
                kind: 'profile_photo',
                repository: _uploads,
                required: false,
                enabled: !_isLoading,
                icon: Icons.account_circle_outlined,
                hint: 'Optional. A clear photo of your face.',
              ),
              _field('password', password: true),
              _field('confirm_password', confirmPassword: true),
            ],
          ),
        ),
      );

  Widget _kycStep() => Form(
        key: _stepKeys[1],
        child: SignupStep(
          title: 'National Identity / KYC',
          description: 'These details support identity verification and courier account safety.',
          child: Column(
            children: [
              _field('government_id_type', hint: 'e.g. NIN, International Passport'),
              _field('government_id_number'),
              DocumentUploadField(
                controller: _controller('government_id_document'),
                label: 'Government ID',
                kind: 'government_id',
                repository: _uploads,
                enabled: !_isLoading,
                icon: Icons.verified_user_outlined,
                hint: 'Photo or scan of your ID',
              ),
              const SignupTrustNote(
                text: 'We use these details to verify your identity and protect patients, pharmacies, and couriers.',
              ),
            ],
          ),
        ),
      );

  Widget _vehicleStep() => Form(
        key: _stepKeys[2],
        child: SignupStep(
          title: 'Vehicle Details',
          description: 'Tell us about the vehicle and driving credentials you will use for deliveries.',
          child: Column(
            children: [
              _field('vehicle_type', hint: 'e.g. Motorcycle, Car, Van'),
              _field('vehicle_registration_number'),
              _field('driver_license_number'),
              _field('driver_license_expiry_date', hint: 'YYYY-MM-DD'),
              DocumentUploadField(
                controller: _controller('driver_license_document'),
                label: "Driver's licence",
                kind: 'driver_licence',
                repository: _uploads,
                enabled: !_isLoading,
                icon: Icons.badge_outlined,
                hint: 'Photo of the front of your licence',
              ),
              _field('delivery_coverage_area', maxLines: 2),
              const SignupTrustNote(
                text: 'These details help us verify that deliveries are handled by an appropriately licensed courier using an approved vehicle.',
              ),
            ],
          ),
        ),
      );

  Widget _documentsStep() => Form(
        key: _stepKeys[3],
        child: SignupStep(
          title: 'Supporting Documents',
          description: 'Upload the remaining documents required to complete your courier application.',
          child: Column(
            children: [
              DocumentUploadField(
                controller: _controller('profile_document'),
                label: 'Supporting document',
                kind: 'courier_supporting_document',
                repository: _uploads,
                enabled: !_isLoading,
                icon: Icons.description_outlined,
                hint: 'For example proof of address or a guarantor letter',
              ),
              _field('emergency_contact_name'),
              _field('emergency_contact_relationship'),
              _field('emergency_contact_phone', keyboardType: TextInputType.phone),
              const SignupTrustNote(
                text: 'These references help complete your courier verification and support a safe delivery network.',
              ),
            ],
          ),
        ),
      );

  Widget _reviewStep() => SignupStep(
        title: 'Review & Submit',
        description: 'Check your information before submitting your courier application.',
        child: Column(
          children: [
            _reviewSection('Personal Details', [
              _reviewRow('Full name', 'full_name'),
              _reviewRow('Email', 'email'),
              _reviewRow('Phone', 'phone_number'),
              _reviewRow('Date of birth', 'date_of_birth'),
              _reviewRow('Residential address', 'residential_address'),
              if (widget.placeIds) _reviewRow('Town', 'location_label'),
            ]),
            _reviewSection('National Identity / KYC', [
              _reviewRow('Government ID type', 'government_id_type'),
              _reviewRow('Government ID number', 'government_id_number'),
              _reviewRow('Government ID document', 'government_id_document'),
            ]),
            _reviewSection('Vehicle Details', [
              _reviewRow('Vehicle type', 'vehicle_type'),
              _reviewRow('Registration number', 'vehicle_registration_number'),
              _reviewRow('Driver license number', 'driver_license_number'),
              _reviewRow('License expiry', 'driver_license_expiry_date'),
              _reviewRow('Driver license document', 'driver_license_document'),
              _reviewRow('Coverage area', 'delivery_coverage_area'),
            ]),
            _reviewSection('Supporting Documents', [
              _reviewRow('Profile document', 'profile_document'),
              _reviewRow('Emergency contact', 'emergency_contact_name'),
              _reviewRow('Relationship', 'emergency_contact_relationship'),
              _reviewRow('Emergency phone', 'emergency_contact_phone'),
            ]),
          ],
        ),
      );

  Widget _reviewSection(String title, List<Widget> rows) => Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 10),
            ...rows,
          ],
        ),
      );

  Widget _reviewRow(String label, String key) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: Text(label, style: Theme.of(context).textTheme.bodySmall)),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Text(
                !_hasValue(key)
                    ? 'Not provided'
                    : (key.endsWith('_document') || key == 'profile_picture')
                        ? 'Uploaded'
                        : _controller(key).text.trim(),
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
      );

  Widget _stepContent() => switch (_currentStep) {
        0 => _personalStep(),
        1 => _kycStep(),
        2 => _vehicleStep(),
        3 => _documentsStep(),
        4 => _reviewStep(),
        _ => const SizedBox.shrink(),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 12, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SignupProgressIndicator(
                    currentStep: _currentStep,
                    totalSteps: _stepTitles.length,
                    currentTitle: _stepTitles[_currentStep],
                  ),
                  const SizedBox(height: 28),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: KeyedSubtree(
                      key: ValueKey(_currentStep),
                      child: _stepContent(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SignupNavigation(
                    onBack: _back,
                    onNext: _next,
                    nextLabel: _currentStep == _stepTitles.length - 1 ? 'Submit application' : 'Next',
                    nextIcon: _currentStep == _stepTitles.length - 1 ? Icons.check : Icons.arrow_forward,
                    isLoading: _isLoading,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
