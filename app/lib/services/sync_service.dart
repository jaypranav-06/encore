import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants.dart';
import '../core/exceptions.dart';
import '../data/repositories/syncable_repository.dart';
import '../models/experience.dart';
import '../models/plan.dart';
import 'connectivity_service.dart';
import 'settings_service.dart';

enum SyncStatus { idle, syncing, offline, error }

/// Orchestrates background synchronisation:
///  * runs when connectivity comes back,
///  * runs every [AppConstants.autoSyncInterval] while online,
///  * runs right after any local write ([requestSync]).
/// View-models listen to [revision] to reload after new data arrives.
class SyncService extends ChangeNotifier {
  SyncService({
    required this.connectivity,
    required this.settings,
    required this.experiences,
    required this.plans,
  }) {
    _wasOnline = connectivity.isOnline;
    connectivity.addListener(_onConnectivityChanged);
  }

  final ConnectivityService connectivity;
  final SettingsService settings;
  final SyncableRepository<Experience> experiences;
  final SyncableRepository<Plan> plans;

  Timer? _timer;
  bool _wasOnline = true;
  bool _queued = false;

  SyncStatus _status = SyncStatus.idle;
  SyncStatus get status => connectivity.isOnline ? _status : SyncStatus.offline;

  String? _lastError;
  String? get lastError => _lastError;

  int _pending = 0;
  int get pendingCount => _pending;

  int _revision = 0;
  int get revision => _revision;

  DateTime? get lastSyncedAt => settings.lastSync;

  bool _sessionExpired = false;
  bool get sessionExpired => _sessionExpired;

  void start() {
    _timer?.cancel();
    _timer = Timer.periodic(AppConstants.autoSyncInterval, (_) => sync());
    refreshPending();
    sync();
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
    _pending = 0;
    _sessionExpired = false;
    _lastError = null;
    _status = SyncStatus.idle;
    _revision++;
    notifyListeners();
  }

  void _onConnectivityChanged() {
    final online = connectivity.isOnline;
    if (online && !_wasOnline) sync(); // back online: flush the queue
    _wasOnline = online;
    notifyListeners();
  }

  /// Called after every local write so changes go up immediately when possible.
  Future<void> requestSync() async {
    await refreshPending();
    await sync();
  }

  Future<void> refreshPending() async {
    _pending = await experiences.pendingCount() + await plans.pendingCount();
    notifyListeners();
  }

  Future<void>? _inFlight;

  /// Runs a sync pass. If one is already running, the caller waits for it
  /// (and one more pass is queued so the newest local change is included).
  Future<void> sync() {
    if (settings.token == null || !connectivity.isOnline) return refreshPending();
    if (_inFlight != null) {
      _queued = true;
      return _inFlight!;
    }
    _inFlight = _run().whenComplete(() => _inFlight = null);
    return _inFlight!;
  }

  Future<void> _run() async {
    _status = SyncStatus.syncing;
    notifyListeners();
    try {
      final a = await experiences.sync();
      final b = await plans.sync();
      final errors = [...a.errors, ...b.errors];
      _lastError = errors.isEmpty ? null : '${errors.length} change(s) were rejected by the server';
      _sessionExpired = false;
      await settings.setLastSync(DateTime.now());
      _status = errors.isEmpty ? SyncStatus.idle : SyncStatus.error;
    } on NetworkException catch (e) {
      _lastError = e.message;
      _status = SyncStatus.error;
    } on ApiException catch (e) {
      _lastError = e.isUnauthorized ? 'Session expired - please log in again' : e.message;
      _sessionExpired = e.isUnauthorized;
      _status = SyncStatus.error;
    } catch (e) {
      _lastError = 'Sync failed: $e';
      _status = SyncStatus.error;
    }
    _revision++;
    await refreshPending();
    if (_queued && connectivity.isOnline && settings.token != null) {
      _queued = false;
      await _run();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    connectivity.removeListener(_onConnectivityChanged);
    super.dispose();
  }
}
