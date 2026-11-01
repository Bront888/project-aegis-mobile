import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Saves half-finished applications so a pharmacist or courier can leave and
/// come back. Passwords are never stored: callers must leave them out.
class SignupDraft {
  const SignupDraft({required this.step, required this.values});

  final int step;
  final Map<String, String> values;
}

class SignupDraftStore {
  SignupDraftStore({FlutterSecureStorage? storage})
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static String _key(String role) => 'signup_draft.$role';

  Future<void> save(String role, SignupDraft draft) async {
    try {
      await _storage.write(
        key: _key(role),
        value: jsonEncode({'step': draft.step, 'values': draft.values}),
      );
    } catch (_) {
      // A draft is a convenience. Never block the form because it failed.
    }
  }

  Future<SignupDraft?> load(String role) async {
    try {
      final raw = await _storage.read(key: _key(role));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final values = decoded['values'];
      final step = decoded['step'];
      if (values is! Map || step is! int) return null;
      return SignupDraft(
        step: step,
        values: values.map((k, v) => MapEntry('$k', '$v')),
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> clear(String role) async {
    try {
      await _storage.delete(key: _key(role));
    } catch (_) {}
  }
}
