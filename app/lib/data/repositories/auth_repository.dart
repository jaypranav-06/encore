import '../../models/app_user.dart';
import '../../services/settings_service.dart';
import '../local/app_database.dart';
import '../remote/api_client.dart';

/// Login, registration and profile calls against /api/auth.
class AuthRepository {
  AuthRepository({required this.client, required this.settings, required this.database});

  final ApiClient client;
  final SettingsService settings;
  final AppDatabase database;

  AppUser? get cachedUser => settings.token == null ? null : settings.user;

  Future<AppUser> login(String email, String password) async {
    final json = await client.post('/auth/login', {'email': email.trim(), 'password': password});
    return _storeSession(json!);
  }

  Future<AppUser> register(String name, String email, String password) async {
    final json = await client.post('/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
    return _storeSession(json!);
  }

  Future<AppUser> updateName(String name) async {
    final json = await client.put('/auth/me', {'name': name.trim()});
    final user = AppUser.fromJson(json!['user'] as Map<String, dynamic>);
    await settings.saveUser(user);
    return user;
  }

  Future<AppUser> _storeSession(Map<String, dynamic> json) async {
    final user = AppUser.fromJson(json['user'] as Map<String, dynamic>);
    // A different account on this device must not see the previous user's cache.
    if (settings.user?.id != user.id) await database.clearAll();
    await settings.saveSession(json['token'] as String, user);
    return user;
  }

  Future<void> logout() async {
    await database.clearAll();
    await settings.clearSession();
  }
}
