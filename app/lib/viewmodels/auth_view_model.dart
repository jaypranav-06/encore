import 'package:flutter/foundation.dart';

import '../core/exceptions.dart';
import '../data/repositories/auth_repository.dart';
import '../models/app_user.dart';
import '../services/sync_service.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({required this.repository, required this.sync}) {
    _user = repository.cachedUser;
    if (_user != null) sync.start(); // restore session (works offline)
  }

  final AuthRepository repository;
  final SyncService sync;

  AppUser? _user;
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  bool _busy = false;
  bool get isBusy => _busy;

  String? _error;
  String? get error => _error;
  Map<String, String> _fieldErrors = {};
  Map<String, String> get fieldErrors => _fieldErrors;

  Future<bool> login(String email, String password) =>
      _run(() => repository.login(email, password));

  Future<bool> register(String name, String email, String password) =>
      _run(() => repository.register(name, email, password));

  Future<bool> _run(Future<AppUser> Function() action) async {
    _busy = true;
    _error = null;
    _fieldErrors = {};
    notifyListeners();
    try {
      _user = await action();
      sync.start();
      return true;
    } on NetworkException catch (e) {
      _error = '${e.message}. You need to be online to sign in.';
    } on ApiException catch (e) {
      _error = e.message;
      _fieldErrors = e.fieldErrors;
    } finally {
      _busy = false;
      notifyListeners();
    }
    return false;
  }

  /// Returns null on success, otherwise an error message.
  Future<String?> updateName(String name) async {
    try {
      _user = await repository.updateName(name);
      notifyListeners();
      return null;
    } on NetworkException {
      return 'You are offline - profile changes need a connection';
    } on ApiException catch (e) {
      return e.message;
    }
  }

  void clearError() {
    _error = null;
    _fieldErrors = {};
    notifyListeners();
  }

  Future<void> logout() async {
    await repository.logout();
    sync.stop(); // bumps the revision so view-models reload the now-empty cache
    _user = null;
    notifyListeners();
  }
}
