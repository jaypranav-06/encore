import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../models/app_user.dart';

/// Small key-value settings persisted with SharedPreferences:
/// API base URL, JWT session token and the cached user profile.
class SettingsService {
  SettingsService(this._prefs);
  final SharedPreferences _prefs;

  static const _kBaseUrl = 'base_url';
  static const _kToken = 'auth_token';
  static const _kUser = 'auth_user';
  static const _kLastSync = 'last_sync';

  String get baseUrl => _prefs.getString(_kBaseUrl) ?? AppConstants.defaultBaseUrl;
  Future<void> setBaseUrl(String url) {
    var clean = url.trim();
    while (clean.endsWith('/')) {
      clean = clean.substring(0, clean.length - 1);
    }
    return _prefs.setString(_kBaseUrl, clean);
  }

  String? get token => _prefs.getString(_kToken);

  AppUser? get user {
    final raw = _prefs.getString(_kUser);
    if (raw == null) return null;
    try {
      return AppUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveSession(String token, AppUser user) async {
    await _prefs.setString(_kToken, token);
    await _prefs.setString(_kUser, jsonEncode(user.toJson()));
  }

  Future<void> saveUser(AppUser user) => _prefs.setString(_kUser, jsonEncode(user.toJson()));

  DateTime? get lastSync {
    final v = _prefs.getString(_kLastSync);
    return v == null ? null : DateTime.tryParse(v);
  }

  Future<void> setLastSync(DateTime t) => _prefs.setString(_kLastSync, t.toIso8601String());

  Future<void> clearSession() async {
    await _prefs.remove(_kToken);
    await _prefs.remove(_kUser);
    await _prefs.remove(_kLastSync);
  }
}
