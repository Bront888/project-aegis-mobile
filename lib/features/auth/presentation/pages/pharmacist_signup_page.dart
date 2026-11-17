import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../core/config/app_flags.dart';
import '../../../location/domain/location.dart';
import '../../../location/presentation/pages/location_picker_page.dart';
import '../../../location/presentation/widgets/location_field.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../../patient/data/repositories/patient_pharmacy_repository_impl.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../data/repositories/signup_draft_store.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/document_upload_repository.dart';
import '../live_document_uploads.dart';
import '../widgets/document_upload_field.dart';
import '../widgets/pharmacy_picker_field.dart';
import '../widgets/signup_navigation.dart';
import '../widgets/signup_progress_indicator.dart';
import '../widgets/signup_step.dart';
import '../widgets/signup_trust_note.dart';

class PharmacistSignupPage extends StatefulWidget {
  const PharmacistSignupPage({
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
  State<PharmacistSignupPage> createState() => _PharmacistSignupPageState();
}

class _PharmacistSignupPageState extends State<PharmacistSignupPage> {
  static const _stepTitles = [
    'Personal Details',
    'Professional Details',
    'Pharmacy Details',
    'National Identity / KYC',
    'Supporting Documents',
    'Review & Submit',
  ];

  final _controllers = <String, TextEditingController>{};
  final _stepKeys = List.generate(5, (_) => GlobalKey<FormState>());
  static const _draftRole = 'pharmacist';
  static const _placeIdKeys = {'state_id', 'lga_id', 'town_id'};
  static const _neverSaved = {'password', 'confirm_password'};

  late final AuthRepository _authRepository;
  late final PatientPharmacyRepositoryImpl _pharmacyRepository;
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
    _pharmacyRepository = PatientPharmacyRepositoryImpl(ApiClient());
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
      // Passwords are never saved, so resume no later than the step that asks
      // for one (Professional Details, index 1).
      _currentStep = draft.step.clamp(0, 1).toInt();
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
    if (_currentStep < 5) {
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
      if (entry.key == 'pharmacy_id' || _placeIdKeys.contains(entry.key)) {
        data[entry.key] = int.tryParse(value);
      } else if (entry.key != 'confirm_password' &&
          entry.key != 'location_label') {
        data[entry.key] = value.isEmpty ? null : value;
      }
    }

    // Keep the account password explicit in the registration payload.
    data['password'] = _controller('password').text;

    try {
      await _authRepository.registerPharmacist(data: data);
      await _draftStore.clear(_draftRole);
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          title: const Text('Application submitted'),
          content: const Text(
            'Your pharmacist account has been created and submitted for verification. You can sign in once the account is ready.',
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
    final data = error.response?.data;
    if (statusCode == 404) return 'The selected pharmacy was not found.';
    if (statusCode == 409) return 'These account or professional credentials are already registered.';
    if (statusCode != null && statusCode >= 500) {
      return 'The service is temporarily unavailable. Please try again.';
    }
    if (data is Map<String, dynamic>) {
      final detail = data['detail'];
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
          if (key == 'pharmacy_id' && int.tryParse(text) == null) {
            return 'Enter a valid pharmacy ID';
          }
          if ((key == 'date_of_birth' || key == 'license_expiry_date') &&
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
        'pcn_number' => 'PCN number',
        'license_number' => 'License number',
        'license_expiry_date' => 'License expiry date',
        'professional_position' => 'Professional position',
        'pharmacy_id' => 'Pharmacy ID',
        'government_id_type' => 'Government ID type',
        'government_id_number' => 'Government ID number',
        'government_id_document' => 'Government ID document reference',
        'professional_document' => 'Professional document reference',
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
        'pcn_number' || 'license_number' || 'license_expiry_date' => Icons.badge_outlined,
        'pharmacy_id' => Icons.local_pharmacy_outlined,
        'government_id_type' || 'government_id_number' || 'government_id_document' => Icons.verified_user_outlined,
        'professional_document' => Icons.description_outlined,
        'professional_position' => Icons.work_outline,
        'emergency_contact_name' || 'emergency_contact_relationship' => Icons.contact_emergency_outlined,
        'profile_picture' => Icons.account_circle_outlined,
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
          title: 'Where do you work?',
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
            ],
          ),
        ),
      );

  Widget _professionalStep() => Form(
        key: _stepKeys[1],
        child: SignupStep(
          title: 'Professional Details',
          description: 'Provide the credentials used to verify your professional status.',
          child: Column(
            children: [
              _field('pcn_number'),
              _field('license_number'),
              _field('license_expiry_date', hint: 'YYYY-MM-DD'),
              _field('professional_position'),
              const SignupTrustNote(
                text: 'Your PCN and license details help us confirm that you are authorized to practise and review medicines on OSBRONT.',
              ),
              _field('password', password: true),
              _field('confirm_password', confirmPassword: true),
            ],
          ),
        ),
      );

  Widget _pharmacyStep() => Form(
        key: _stepKeys[2],
        child: SignupStep(
          title: 'Pharmacy Details',
          description: 'Link your professional account to the pharmacy you work with.',
          child: Column(
            children: [
              PharmacyPickerField(
                controller: _controller('pharmacy_id'),
                repository: _pharmacyRepository,
                enabled: !_isLoading,
              ),
              _info('We use your pharmacy association to route professional activity correctly.'),
            ],
          ),
        ),
      );

  Widget _kycStep() => Form(
        key: _stepKeys[3],
        child: SignupStep(
          title: 'National Identity / KYC',
          description: 'These details support identity verification and account safety.',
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
                text: 'We use these details to verify your identity and protect patients, pharmacies, and the OSBRONT network.',
              ),
            ],
          ),
        ),
      );

  Widget _documentsStep() => Form(
        key: _stepKeys[4],
        child: SignupStep(
          title: 'Supporting Documents',
          description: 'Upload the documents required to complete your application.',
          child: Column(
            children: [
              DocumentUploadField(
                controller: _controller('professional_document'),
                label: 'Practice licence',
                kind: 'professional_licence',
                repository: _uploads,
                enabled: !_isLoading,
                icon: Icons.description_outlined,
                hint: 'Your PCN or practice licence',
              ),
              _field('emergency_contact_name'),
              _field('emergency_contact_relationship'),
              _field('emergency_contact_phone', keyboardType: TextInputType.phone),
              const SignupTrustNote(
                text: 'These references support verification of your professional status and help us keep the OSBRONT network trustworthy.',
              ),
            ],
          ),
        ),
      );

  Widget _reviewStep() => SignupStep(
        title: 'Review & Submit',
        description: 'Check your information before submitting your pharmacist application.',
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
            _reviewSection('Professional Details', [
              _reviewRow('PCN number', 'pcn_number'),
              _reviewRow('License number', 'license_number'),
              _reviewRow('License expiry', 'license_expiry_date'),
              _reviewRow('Position', 'professional_position'),
            ]),
            _reviewSection('Pharmacy & KYC', [
              _reviewRow('Pharmacy ID', 'pharmacy_id'),
              _reviewRow('Government ID type', 'government_id_type'),
              _reviewRow('Government ID number', 'government_id_number'),
            ]),
            _reviewSection('Supporting Documents', [
              _reviewRow('Professional document', 'professional_document'),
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

  Widget _info(String text) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.55),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: Theme.of(context).textTheme.bodySmall)),
          ],
        ),
      );

  Widget _stepContent() => switch (_currentStep) {
        0 => _personalStep(),
        1 => _professionalStep(),
        2 => _pharmacyStep(),
        3 => _kycStep(),
        4 => _documentsStep(),
        _ => _reviewStep(),
      };

  @override
  Widget build(BuildContext context) {
    final isReview = _currentStep == 5;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pharmacist Application'),
        leading: IconButton(
          tooltip: 'Back',
          onPressed: _isLoading ? null : _back,
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
                  child: SignupProgressIndicator(
                    currentStep: _currentStep,
                    totalSteps: _stepTitles.length,
                    currentTitle: _stepTitles[_currentStep],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 180),
                      switchInCurve: Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      child: KeyedSubtree(
                        key: ValueKey(_currentStep),
                        child: _stepContent(),
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
                  child: SignupNavigation(
                    onBack: _currentStep == 0 ? null : _back,
                    onNext: _next,
                    nextLabel: isReview ? 'Submit Application' : 'Next',
                    nextIcon: isReview ? Icons.check : Icons.arrow_forward,
                    isLoading: _isLoading,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
