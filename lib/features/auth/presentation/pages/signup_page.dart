import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../core/config/app_flags.dart';
import '../../../../core/network/api_client.dart';
import '../../../location/domain/location.dart';
import '../../../location/presentation/pages/location_picker_page.dart';
import '../../../location/presentation/widgets/location_field.dart';
import '../../../../core/storage/secure_storage.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/authenticated_user.dart';
import '../../domain/repositories/auth_repository.dart';
import 'courier_signup_page.dart';
import 'pharmacist_signup_page.dart';

class SignupPage extends StatefulWidget {
  const SignupPage({
    super.key,
    this.role = UserRole.patient,
    this.onAuthenticated,
    this.location,
    this.placeIds = AppFlags.townIds,
  });

  final UserRole role;
  final VoidCallback? onAuthenticated;

  /// The patient's usual town, picked from the list (contract update #10).
  /// Shown only when [placeIds] is true (`OSBRONT_TOWN_IDS`).
  final LocationRepository? location;
  final bool placeIds;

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

  TextEditingController _controller(String key) =>
      _controllers.putIfAbsent(key, TextEditingController.new);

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
    _fields.addAll([
      'full_name',
      'email',
      'phone_number',
      'password',
      'confirm_password',
    ]);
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
    final email = _controller('email').text.trim();
    final password = _controller('password').text;

    try {
      await _authRepository.registerPatient(
        fullName: _controller('full_name').text.trim(),
        email: email,
        phoneNumber: _controller('phone_number').text.trim(),
        password: password,
        placeIds: widget.placeIds ? _placeIds() : null,
      );
      await _authRepository.login(
        email: email,
        password: password,
        role: widget.role.name,
      );
      if (!mounted) return;
      widget.onAuthenticated?.call();
      Navigator.of(context).popUntil((route) => route.isFirst);
    } on DioException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_apiErrorMessage(error))),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to create the account. Please try again.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Map<String, int>? _placeIds() {
    final ids = {
      'state_id': int.tryParse(_controller('state_id').text),
      'lga_id': int.tryParse(_controller('lga_id').text),
      'town_id': int.tryParse(_controller('town_id').text),
    };
    if (ids.values.any((v) => v == null)) return null;
    return {for (final e in ids.entries) e.key: e.value!};
  }

  String _apiErrorMessage(DioException error) {
    final statusCode = error.response?.statusCode;
    final data = error.response?.data;
    if (statusCode == 409) {
      return 'These account credentials are already registered.';
    }
    if (statusCode != null && statusCode >= 500) {
      return 'The service is temporarily unavailable. Please try again.';
    }
    if (data is Map<String, dynamic> && data['detail'] is String) {
      return data['detail'] as String;
    }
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
        _ => key,
      };

  Widget _field(String key, ThemeData theme, Color foreground) {
    final controller = _controller(key);
    final isPassword = key == 'password' || key == 'confirm_password';
    final obscure = key == 'password'
        ? _obscurePassword
        : _obscureConfirmPassword;

    return TextFormField(
      controller: controller,
      obscureText: isPassword && obscure,
      keyboardType: key == 'phone_number'
          ? TextInputType.phone
          : key == 'email'
              ? TextInputType.emailAddress
              : TextInputType.text,
      textInputAction: TextInputAction.next,
      decoration: InputDecoration(
        labelText: _label(key),
        prefixIcon: Icon(
          key == 'full_name'
              ? Icons.person_outline
              : key == 'email'
                  ? Icons.email_outlined
                  : key == 'phone_number'
                      ? Icons.phone_outlined
                      : Icons.lock_outline,
        ),
        suffixIcon: isPassword
            ? IconButton(
                onPressed: _isLoading
                    ? null
                    : () => setState(() {
                          if (key == 'password') {
                            _obscurePassword = !_obscurePassword;
                          } else {
                            _obscureConfirmPassword =
                                !_obscureConfirmPassword;
                          }
                        }),
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
              )
            : null,
      ),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (text.isEmpty) return 'Enter ${_label(key).toLowerCase()}';
        if (key == 'email' && !text.contains('@')) {
          return 'Enter a valid email address';
        }
        if (key == 'password' && text.length < 8) {
          return 'Use at least 8 characters';
        }
        if (key == 'confirm_password' &&
            text != _controller('password').text) {
          return 'Passwords do not match';
        }
        return null;
      },
    );
  }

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
                        child: const Icon(
                          Icons.person_add_outlined,
                          size: 27,
                          color: AppTheme.osbrontBlue,
                        ),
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
                    _field('full_name', theme, colorScheme.onSurface),
                    const SizedBox(height: 14),
                    _field('email', theme, colorScheme.onSurface),
                    const SizedBox(height: 14),
                    _field('phone_number', theme, colorScheme.onSurface),
                    const SizedBox(height: 14),
                    if (widget.placeIds) ...[
                      LocationField(
                        stateId: _controller('state_id'),
                        lgaId: _controller('lga_id'),
                        townId: _controller('town_id'),
                        label: _controller('location_label'),
                        repository:
                            widget.location ?? defaultLocationRepository(),
                        title: 'Where do you usually order?',
                        labelText: 'Your usual town',
                        enabled: !_isLoading,
                      ),
                      const SizedBox(height: 14),
                    ],
                    _field('password', theme, colorScheme.onSurface),
                    const SizedBox(height: 14),
                    _field(
                      'confirm_password',
                      theme,
                      colorScheme.onSurface,
                    ),
                    const SizedBox(height: 24),
                    FilledButton(
                      onPressed: _isLoading ? null : _submit,
                      child: _isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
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
