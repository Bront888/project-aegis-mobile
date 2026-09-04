import 'package:flutter/material.dart';

import '../core/storage/secure_storage.dart';
import '../features/auth/domain/entities/authenticated_user.dart';
import '../features/auth/presentation/pages/login_page.dart';
import 'theme/app_theme.dart';

class AegisApp extends StatelessWidget {
  const AegisApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'OSBRONT',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final SecureStorage _secureStorage = SecureStorage();

  AuthenticatedUser? _user;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    final user = await _secureStorage.readSession();

    if (!mounted) return;

    setState(() {
      _user = user;
      _isLoading = false;
    });
  }

  Future<void> _logout() async {
    await _secureStorage.clearSession();

    if (!mounted) return;

    setState(() {
      _user = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _SessionLoadingPage();
    }

    if (_user == null) {
      return const LoginRolePage();
    }

    return _AuthenticatedPlaceholder(
      user: _user!,
      onLogout: _logout,
    );
  }
}

class _SessionLoadingPage extends StatelessWidget {
  const _SessionLoadingPage();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(
          color: AppTheme.osbrontBlue,
          semanticsLabel: 'Restoring session',
        ),
      ),
    );
  }
}

class _AuthenticatedPlaceholder extends StatelessWidget {
  const _AuthenticatedPlaceholder({required this.user, required this.onLogout});

  final AuthenticatedUser user;
  final VoidCallback onLogout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('OSBRONT'),
        actions: [
          IconButton(
            onPressed: onLogout,
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Welcome back, ${user.fullName}',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: AppTheme.deepNavy,
                    fontWeight: FontWeight.w700,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  user.role.name,
                  style: theme.textTheme.bodyLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class LoginRolePage extends StatelessWidget {
  const LoginRolePage({super.key});

  void _openLogin(BuildContext context, UserRole role) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => LoginPage(role: role)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(28, 48, 28, 40),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'OSBRONT',
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: AppTheme.osbrontBlue,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 2.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Every Life Within Reach.',
                    style: theme.textTheme.bodyLarge?.copyWith(
                      color: isDark ? AppTheme.pureWhite : AppTheme.deepNavy,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.2,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 56),
                  Text(
                    'Sign in as',
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: isDark ? AppTheme.pureWhite : AppTheme.deepNavy,
                      fontWeight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  _RoleButton(
                    label: 'Patient',
                    icon: Icons.person_outline,
                    onPressed: () => _openLogin(context, UserRole.patient),
                  ),
                  const SizedBox(height: 14),
                  _RoleButton(
                    label: 'Pharmacist',
                    icon: Icons.local_pharmacy_outlined,
                    onPressed: () => _openLogin(context, UserRole.pharmacist),
                  ),
                  const SizedBox(height: 14),
                  _RoleButton(
                    label: 'Courier',
                    icon: Icons.delivery_dining_outlined,
                    onPressed: () => _openLogin(context, UserRole.courier),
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

class _RoleButton extends StatelessWidget {
  const _RoleButton({required this.label, required this.icon, required this.onPressed});

  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 60,
      child: OutlinedButton.icon(
        onPressed: onPressed,
        icon: const Icon(Icons.arrow_forward, color: AppTheme.osbrontBlue),
        label: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: AppTheme.osbrontBlue),
            const SizedBox(width: 12),
            Text(label),
          ],
        ),
      ),
    );
  }
}
