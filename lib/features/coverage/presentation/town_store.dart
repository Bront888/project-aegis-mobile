import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../domain/coverage.dart';

/// Where the chosen town is kept on the device.
abstract class TownStorage {
  Future<Town?> read();
  Future<void> write(Town town);
  Future<void> clear();
}

class InMemoryTownStorage implements TownStorage {
  Town? _town;

  @override
  Future<Town?> read() async => _town;

  @override
  Future<void> write(Town town) async => _town = town;

  @override
  Future<void> clear() async => _town = null;
}

/// A town name is not secret, but it lives in the same store as the session so
/// that logging out (which wipes that store) also forgets it.
class SecureTownStorage implements TownStorage {
  SecureTownStorage([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  static const _townKey = 'shop.town';
  static const _nameKey = 'shop.town_name';
  static const _idKey = 'shop.town_id';
  static const _lgaKey = 'shop.town_lga';
  static const _stateKey = 'shop.town_state';

  final FlutterSecureStorage _storage;

  @override
  Future<Town?> read() async {
    final town = await _storage.read(key: _townKey);
    final name = await _storage.read(key: _nameKey);
    if (town == null || town.isEmpty) return null;
    return Town(
      town: town,
      displayName: name ?? town,
      id: int.tryParse(await _storage.read(key: _idKey) ?? ''),
      lga: await _storage.read(key: _lgaKey),
      state: await _storage.read(key: _stateKey),
    );
  }

  @override
  Future<void> write(Town town) async {
    await _storage.write(key: _townKey, value: town.town);
    await _storage.write(key: _nameKey, value: town.displayName);
    await _write(_idKey, town.id?.toString());
    await _write(_lgaKey, town.lga);
    await _write(_stateKey, town.state);
  }

  @override
  Future<void> clear() async {
    await _storage.delete(key: _townKey);
    await _storage.delete(key: _nameKey);
    await _storage.delete(key: _idKey);
    await _storage.delete(key: _lgaKey);
    await _storage.delete(key: _stateKey);
  }

  Future<void> _write(String key, String? value) => value == null
      ? _storage.delete(key: key)
      : _storage.write(key: key, value: value);
}

/// The town the patient is ordering in. Catalog calls and checkout use it.
class TownStore extends ChangeNotifier {
  TownStore({TownStorage? storage}) : _storage = storage ?? InMemoryTownStorage();

  final TownStorage _storage;
  Town? _town;
  bool _loaded = false;

  Town? get town => _town;

  /// False until the saved choice has been read from the device.
  bool get isLoaded => _loaded;

  Future<void> load() async {
    try {
      _town = await _storage.read();
    } catch (_) {
      _town = null;
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> select(Town town) async {
    _town = town;
    _loaded = true;
    notifyListeners();
    try {
      await _storage.write(town);
    } catch (_) {
      // Remembering the choice is a convenience; the choice itself still holds.
    }
  }

  Future<void> clear() async {
    _town = null;
    notifyListeners();
    try {
      await _storage.clear();
    } catch (_) {}
  }
}
