import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../data/repositories/syncable_repository.dart';
import '../models/experience.dart';
import '../models/journal_stats.dart';
import '../services/sync_service.dart';

/// State + business logic for the journal (list, search, filter, CRUD, stats).
class ExperienceViewModel extends ChangeNotifier {
  ExperienceViewModel({required this.repository, required this.sync, Uuid? uuid})
      : _uuid = uuid ?? const Uuid() {
    _lastRevision = sync.revision;
    sync.addListener(_onSyncChanged);
    load();
  }

  final SyncableRepository<Experience> repository;
  final SyncService sync;
  final Uuid _uuid;
  int _lastRevision = 0;

  List<Experience> _items = [];
  List<Experience> get items => List.unmodifiable(_items);

  bool _loading = true;
  bool get isLoading => _loading;

  String _query = '';
  String get query => _query;
  EventCategory? _category;
  EventCategory? get category => _category;

  JournalStats get stats => JournalStats.from(_items);

  List<Experience> get filtered {
    final q = _query.trim().toLowerCase();
    return _items.where((e) {
      if (_category != null && e.category != _category) return false;
      if (q.isEmpty) return true;
      return e.title.toLowerCase().contains(q) ||
          e.venue.toLowerCase().contains(q) ||
          e.companions.toLowerCase().contains(q) ||
          e.notes.toLowerCase().contains(q);
    }).toList();
  }

  List<Experience> get recent => _items.take(3).toList();

  void _onSyncChanged() {
    if (sync.revision != _lastRevision) {
      _lastRevision = sync.revision;
      load();
    }
  }

  Future<void> load() async {
    _items = await repository.getAll();
    _loading = false;
    notifyListeners();
  }

  void setQuery(String value) {
    _query = value;
    notifyListeners();
  }

  void setCategory(EventCategory? value) {
    _category = value;
    notifyListeners();
  }

  Experience? byId(String id) {
    for (final e in _items) {
      if (e.id == id) return e;
    }
    return null;
  }

  Future<Experience> add({
    required String title,
    required EventCategory category,
    required String venue,
    required DateTime date,
    required int rating,
    required Mood mood,
    double spend = 0,
    String companions = '',
    String notes = '',
  }) async {
    final now = DateTime.now().toUtc();
    final e = Experience(
      id: _uuid.v4(),
      title: title.trim(),
      category: category,
      venue: venue.trim(),
      date: date,
      rating: rating,
      mood: mood,
      spend: spend,
      companions: companions.trim(),
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await repository.create(e);
    await _afterWrite();
    return e;
  }

  Future<void> edit(Experience updated) async {
    await repository.update(updated.copyWith(updatedAt: DateTime.now().toUtc()));
    await _afterWrite();
  }

  Future<void> remove(String id) async {
    await repository.delete(id);
    await _afterWrite();
  }

  /// Puts a deleted record back (used by the "Undo" snackbar).
  Future<void> restore(Experience e) async {
    await repository.create(e.copyWith(updatedAt: DateTime.now().toUtc()));
    await _afterWrite();
  }

  Future<void> _afterWrite() async {
    await load();
    sync.requestSync(); // fire and forget - UI never waits on the network
  }

  @override
  void dispose() {
    sync.removeListener(_onSyncChanged);
    super.dispose();
  }
}
