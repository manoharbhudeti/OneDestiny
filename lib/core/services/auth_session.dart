import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class AuthSession {
  AuthSession._();
  static final instance = AuthSession._();

  @visibleForTesting
  AuthSession.forTest();

  static const _key = 'customer_session_v1';
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );

  int? _userId;
  String? _token;
  String? _refreshToken;
  DateTime? _expiresAt;
  bool _remember = false;
  Future<void> _pending = Future.value();

  int? get userId => _userId;
  String? get token => _token;
  String? get refreshToken => _refreshToken;
  DateTime? get expiresAt => _expiresAt;

  Future<void> restore() async {
    try {
      final raw = await _storage.read(key: _key);
      if (raw == null) return;
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final id = data['userId'] as int;
      final access = data['token'] as String;
      final refresh = data['refreshToken'] as String;
      final expiry = DateTime.tryParse(data['expiresAt'] as String? ?? '');
      if (id <= 0 || access.isEmpty || refresh.isEmpty) {
        throw const FormatException();
      }
      _userId = id;
      _token = access;
      _refreshToken = refresh;
      _expiresAt = expiry;
      _remember = true;
    } on FormatException {
      await clear();
    } on TypeError {
      await clear();
    } catch (_) {
      debugPrint('Secure session unavailable at startup.');
    }
  }

  Future<void> start({
    required int userId,
    required String token,
    String? refreshToken,
    DateTime? expiresAt,
  }) {
    _userId = userId;
    _token = token;
    _refreshToken = refreshToken;
    _expiresAt = expiresAt;
    _remember = false;
    return _save();
  }

  // Only resume accounts that passed the app's onboarding checks.
  Future<void> rememberAfterOnboarding() {
    if (_userId == null || _token == null) return Future.value();
    _remember = true;
    return _save();
  }

  Future<void> renew({
    required String token,
    String? refreshToken,
    DateTime? expiresAt,
  }) {
    _token = token;
    if (refreshToken != null && refreshToken.isNotEmpty) {
      _refreshToken = refreshToken;
    }
    _expiresAt = expiresAt;
    return _save();
  }

  Future<void> clear() {
    _userId = null;
    _token = null;
    _refreshToken = null;
    _expiresAt = null;
    _remember = false;
    return _save();
  }

  // Serialize writes so a late refresh cannot overwrite a subsequent logout.
  Future<void> _save() {
    final value = _remember && (_refreshToken?.isNotEmpty ?? false)
        ? jsonEncode({
            'userId': _userId,
            'token': _token,
            'refreshToken': _refreshToken,
            'expiresAt': _expiresAt?.toUtc().toIso8601String(),
          })
        : null;

    return _pending = _pending.then((_) async {
      try {
        if (value == null) {
          await _storage.delete(key: _key);
        } else {
          await _storage.write(key: _key, value: value);
        }
      } catch (_) {
        debugPrint('Unable to update secure session storage.');
      }
    });
  }
}
