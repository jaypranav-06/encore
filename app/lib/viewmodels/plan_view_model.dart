import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../core/constants.dart';
import '../data/repositories/syncable_repository.dart';
import '../models/plan.dart';
import '../services/sync_service.dart';

enum PlanFilter { upcoming, booked, wishlist, past }

class PlanViewModel extends ChangeNotifier {
  PlanViewModel({required this.repository, required this.sync, Uuid? uuid})
      : _uuid = uuid ?? const Uuid() {
    _lastRevision = sync.revision;
    sync.addListener(_onSyncChanged);
    load();
  }

  final SyncableRepository<Plan> repository;
  final SyncService sync;
  final Uuid _uuid;
  int _lastRevision = 0;

  List<Plan> _items = [];
  bool _loading = true;
  bool get isLoading => _loading;

  PlanFilter _filter = PlanFilter.upcoming;
  PlanFilter get filter => _filter;

  /// Upcoming first (soonest at the top), past events last.
  List<Plan> get all {
    final now = DateTime.now();
    final upcoming = _items.where((p) => !p.isPast(now)).toList()
      ..sort((a, b) => a.eventDate.compareTo(b.eventDate));
    final past = _items.where((p) => p.isPast(now)).toList()
      ..sort((a, b) => b.eventDate.compareTo(a.eventDate));
    return [...upcoming, ...past];
  }

  List<Plan> get filtered {
    final now = DateTime.now();
    return all.where((p) {
      switch (_filter) {
        case PlanFilter.upcoming:
          return !p.isPast(now);
        case PlanFilter.booked:
          return !p.isPast(now) && p.ticketStatus == TicketStatus.booked;
        case PlanFilter.wishlist:
          return !p.isPast(now) && p.ticketStatus == TicketStatus.wishlist;
        case PlanFilter.past:
          return p.isPast(now);
      }
    }).toList();
  }

  Plan? get nextUp {
    final now = DateTime.now();
    for (final p in all) {
      if (!p.isPast(now)) return p;
    }
    return null;
  }

  int get upcomingCount => all.where((p) => !p.isPast()).length;

  double get upcomingBudget =>
      all.where((p) => !p.isPast()).fold(0.0, (sum, p) => sum + p.budget);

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

  void setFilter(PlanFilter f) {
    _filter = f;
    notifyListeners();
  }

  Plan? byId(String id) {
    for (final p in _items) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<Plan> add({
    required String title,
    required EventCategory category,
    required String venue,
    required DateTime eventDate,
    double budget = 0,
    TicketStatus ticketStatus = TicketStatus.wishlist,
    String notes = '',
  }) async {
    final now = DateTime.now().toUtc();
    final plan = Plan(
      id: _uuid.v4(),
      title: title.trim(),
      category: category,
      venue: venue.trim(),
      eventDate: eventDate,
      budget: budget,
      ticketStatus: ticketStatus,
      notes: notes.trim(),
      createdAt: now,
      updatedAt: now,
    );
    await repository.create(plan);
    await _afterWrite();
    return plan;
  }

  Future<void> edit(Plan updated) async {
    await repository.update(updated.copyWith(updatedAt: DateTime.now().toUtc()));
    await _afterWrite();
  }

  Future<void> toggleBooked(Plan plan) => edit(plan.copyWith(
        ticketStatus: plan.ticketStatus == TicketStatus.booked ? TicketStatus.wishlist : TicketStatus.booked,
      ));

  Future<void> remove(String id) async {
    await repository.delete(id);
    await _afterWrite();
  }

  Future<void> restore(Plan p) async {
    await repository.create(p.copyWith(updatedAt: DateTime.now().toUtc()));
    await _afterWrite();
  }

  Future<void> _afterWrite() async {
    await load();
    sync.requestSync();
  }

  @override
  void dispose() {
    sync.removeListener(_onSyncChanged);
    super.dispose();
  }
}
