import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../domain/repositories/auth_repository.dart';
import 'courier_signup_page.dart';
import 'pharmacist_signup_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({super.key, this.role = UserRole.patient, this.onRegistered});

  final UserRole role;
  final VoidCallback? onRegistered;

  @override
  State<SignupPage> createState() => _SignupPageState();
}

class _SignupPageState extends State<SignupPage> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  late final AuthRepository _authRepository;
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  final _fields = <String>[];

  TextEditingController _controller(String key) {
    return _controllers.putIfAbsent(key, TextEditingController.new);
  }

  bool get _isPatient => widget.role == UserRole.patient;
  String get _roleLabel => switch (widget.role) {
        UserRole.patient => 'Patient',
        UserRole.pharmacist => 'Pharmacist',
        UserRole.courier => 'Courier',
        UserRole.admin => 'Admin',
      };

  @override
  void initState() {
    super.initState();
    _authRepository = AuthRepositoryImpl(ApiClient(), SecureStorage());
    _fields.addAll(['full_name', 'email', 'phone_number', 'password', 'confirm_password']);
    if (widget.role == UserRole.pharmacist) {
      _fields.addAll([
        'date_of_birth', 'residential_address', 'profile_picture', 'pcn_number',
        'license_number', 'license_expiry_date', 'professional_document',
        'government_id_type', 'government_id_number', 'government_id_document',
        'pharmacy_id', 'professional_position', 'emergency_contact_name',
        'emergency_contact_relationship', 'emergency_contact_phone',
      ]);
    } else if (widget.role == UserRole.courier) {
      _fields.addAll([
        'date_of_birth', 'residential_address', 'profile_picture',
        'government_id_type', 'government_id_number', 'government_id_document',
        'profile_document', 'vehicle_type', 'vehicle_registration_number',
        'driver_license_number', 'driver_license_expiry_date', 'driver_license_document',
        'delivery_coverage_area', 'emergency_contact_name',
        'emergency_contact_relationship', 'emergency_contact_phone',
      ]);
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() => _isLoading = true);

    try {
      if (_isPatient) {
        await _authRepository.registerPatient(
          fullName: _controller('full_name').text.trim(),
          email: _controller('email').text.trim(),
          phoneNumber: _controller('phone_number').text.trim(),
          password: _controller('password').text,
        );
      } else {
        final data = <String, dynamic>{};
        for (final key in _fields) {
          if (key == 'confirm_password') continue;
          final value = _controller(key).text.trim();
          if (key == 'pharmacy_id') {
            data[key] = int.tryParse(value);
          } else {
            data[key] = value.isEmpty ? null : value;
          }
        }
        if (widget.role == UserRole.pharmacist) {
          await _authRepository.registerPharmacist(data: data);
        } else {
          await _authRepository.registerCourier(data: data);
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$_roleLabel account created. You can sign in now.')),
      );
      Navigator.of(context).pop();
      widget.onRegistered?.call();
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_apiErrorMessage(error))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to create the account. Please try again.')),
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
    if (statusCode != null && statusCode >= 500) return 'The service is temporarily unavailable. Please try again.';
    if (data is Map<String, dynamic> && data['detail'] is String) return data['detail'] as String;
    if (error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout) {
      return 'Unable to reach OSBRONT. Check your connection and try again.';
    }
    return 'Unable to create the account. Please try again.';
  }

  String _label(String key) => switch (key) {
        'full_name' => 'Full name',
        'email' => 'Email address',
        'phone_number' => 'Phone number',
        'password' => 'Password',
        'confirm_password' => 'Confirm password',
        'date_of_birth' => 'Date of birth (YYYY-MM-DD)',
        'residential_address' => 'Residential address',
        'profile_picture' => 'Profile picture reference (optional)',
        'pcn_number' => 'PCN number',
        'license_number' => 'License number',
        'license_expiry_date' => 'License expiry date (YYYY-MM-DD)',
        'professional_document' => 'Professional document reference',
        'government_id_type' => 'Government ID type',
        'government_id_number' => 'Government ID number',
        'government_id_document' => 'Government ID document reference',
        'pharmacy_id' => 'Pharmacy ID',
        'professional_position' => 'Professional position',
        'profile_document' => 'Profile document reference',
        'vehicle_type' => 'Vehicle type',
        'vehicle_registration_number' => 'Vehicle registration number',
        'driver_license_number' => 'Driver license number',
        'driver_license_expiry_date' => 'Driver license expiry date (YYYY-MM-DD)',
        'driver_license_document' => 'Driver license document reference',
        'delivery_coverage_area' => 'Delivery coverage area',
        'emergency_contact_name' => 'Emergency contact name',
        'emergency_contact_relationship' => 'Emergency contact relationship',
        'emergency_contact_phone' => 'Emergency contact phone',
        _ => key,
      };

  bool _required(String key) => key != 'profile_picture';

  Widget _field(String key, ThemeData theme, Color foreground) {
    final controller = _controller(key);
    final isPassword = key == 'password' || key == 'confirm_password';
    final obscure = key == 'password' ? _obscurePassword : _obscureConfirmPassword;
    return TextFormField(
      controller: controller,
      obscureText: isPassword && obscure,
      keyboardType: key.contains('phone')
          ? TextInputType.phone
          : key.contains('email')
              ? TextInputType.emailAddress
              : TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: _label(key),
        prefixIcon: Icon(_icon(key)),
        suffixIcon: isPassword
            ? IconButton(
                onPressed: _isLoading
                    ? null
                    : () => setState(() {
                          if (key == 'password') {
                            _obscurePassword = !_obscurePassword;
                          } else {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
                          }
                        }),
                icon: Icon(obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
              )
            : null,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (_required(key) && text.isEmpty) return 'Enter ${_label(key).toLowerCase()}';
        if (key == 'email' && text.isNotEmpty && !text.contains('@')) return 'Enter a valid email address';
        if (key == 'password' && text.length < 8) return 'Use at least 8 characters';
        if (key == 'confirm_password' && text != _controller('password').text) return 'Passwords do not match';
        if (key == 'pharmacy_id' && int.tryParse(text) == null) return 'Enter a valid pharmacy ID';
        return null;
      },
    );
  }

  IconData _icon(String key) => switch (key) {
        'full_name' => Icons.person_outline,
        'email' => Icons.email_outlined,
        'phone_number' || 'emergency_contact_phone' => Icons.phone_outlined,
        'password' || 'confirm_password' => Icons.lock_outline,
        'date_of_birth' => Icons.calendar_today_outlined,
        'residential_address' => Icons.home_outlined,
        'pharmacy_id' => Icons.local_pharmacy_outlined,
        'vehicle_type' => Icons.directions_car_outlined,
        'delivery_coverage_area' => Icons.location_on_outlined,
        'emergency_contact_name' || 'emergency_contact_relationship' => Icons.contact_emergency_outlined,
        _ => Icons.badge_outlined,
      };

  @override
  Widget build(BuildContext context) {
    if (widget.role == UserRole.pharmacist) {
      return const PharmacistSignupPage();
    }
    if (widget.role == UserRole.courier) {
      return const CourierSignupPage();
    }
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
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
            padding: const EdgeInsets.fromLTRB(28, 8, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Align(
                      child: Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: AppTheme.osbrontBlue.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.person_add_outlined, size: 27, color: AppTheme.osbrontBlue),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      'Create your account',
                      style: theme.textTheme.headlineMedium?.copyWith(
                        color: colorScheme.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 7),
                    Text(
                      'Create your OSBRONT $_roleLabel account.',
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 28),
                    for (var i = 0; i < _fields.length; i++) ...[
                      _field(_fields[i], theme, colorScheme.onSurface),
                      if (i < _fields.length - 1) const SizedBox(height: 14),
                    ],
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                          : const Text('Create account'),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'Every Life Within Reach.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.2,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
