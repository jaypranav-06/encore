import 'package:encore/core/constants.dart';
import 'package:encore/core/validators.dart';
import 'package:encore/models/experience.dart';
import 'package:encore/models/journal_stats.dart';
import 'package:flutter_test/flutter_test.dart';

Experience exp({
  String id = 'a',
  DateTime? date,
  int rating = 4,
  double spend = 1000,
  EventCategory category = EventCategory.concert,
  Mood mood = Mood.happy,
}) {
  final d = date ?? DateTime(2026, 12, 1, 19);
  return Experience(
    id: id,
    title: 'Show $id',
    category: category,
    venue: 'Venue',
    date: d,
    rating: rating,
    mood: mood,
    spend: spend,
    createdAt: d,
    updatedAt: d,
  );
}

void main() {
  group('Experience mapping', () {
    test('JSON round trip keeps every API field', () {
      final e = exp(id: 'x1', category: EventCategory.theatre, mood: Mood.ecstatic);
      final back = Experience.fromJson(e.toJson());
      expect(back.id, 'x1');
      expect(back.category, EventCategory.theatre);
      expect(back.mood, Mood.ecstatic);
      expect(back.date.toUtc(), e.date.toUtc());
      expect(back.spend, 1000);
    });

    test('DB row keeps the local sync_state, JSON never sends it', () {
      final e = exp().withSyncState(SyncState.pendingUpdate);
      expect(e.toDb()['sync_state'], 'pending_update');
      expect(Experience.fromDb(e.toDb()).syncState, SyncState.pendingUpdate);
      expect(e.toJson().containsKey('sync_state'), isFalse);
    });

    test('unknown category from server falls back to "other"', () {
      final json = exp().toJson()..['category'] = 'karaoke';
      expect(Experience.fromJson(json).category, EventCategory.other);
    });
  });

  group('JournalStats', () {
    final now = DateTime(2026, 12, 13);
    final items = [
      exp(id: '1', date: DateTime(2026, 12, 5), rating: 5, spend: 3000),
      exp(id: '2', date: DateTime(2026, 12, 10), rating: 3, spend: 2000, category: EventCategory.movie),
      exp(id: '3', date: DateTime(2026, 10, 2), rating: 4, spend: 1000),
      exp(id: '4', date: DateTime(2025, 1, 1), rating: 4, spend: 500), // outside 6-month window
    ];
    final s = JournalStats.from(items, now: now);

    test('totals and averages', () {
      expect(s.total, 4);
      expect(s.averageRating, 4.0);
      expect(s.totalSpend, 6500);
      expect(s.averageSpend, 1625);
    });

    test('this-month figures only count December 2026', () {
      expect(s.thisMonthCount, 2);
      expect(s.spendThisMonth, 5000);
    });

    test('six month buckets, oldest first, with correct sums', () {
      expect(s.monthlySpend.length, 6);
      expect(s.monthlySpend.first.key, DateTime(2026, 7));
      expect(s.monthlySpend.last.key, DateTime(2026, 12));
      expect(s.monthlySpend.last.value, 5000);
      expect(s.monthlySpend[3].value, 1000); // October
    });

    test('favourite category is the most frequent', () {
      expect(s.favouriteCategory, EventCategory.concert);
    });

    test('empty journal does not divide by zero', () {
      final e = JournalStats.from([], now: now);
      expect(e.averageRating, 0);
      expect(e.averageSpend, 0);
      expect(e.favouriteCategory, isNull);
    });
  });

  group('Validators', () {
    test('email', () {
      expect(Validators.email(''), isNotNull);
      expect(Validators.email('nope'), isNotNull);
      expect(Validators.email('me@esoft.lk'), isNull);
    });

    test('password needs 6+ characters', () {
      expect(Validators.password('12345'), isNotNull);
      expect(Validators.password('123456'), isNull);
    });

    test('required text trims and enforces max length', () {
      expect(Validators.requiredText('   ', field: 'Title'), 'Title is required');
      expect(Validators.requiredText('a' * 81, field: 'Title'), isNotNull);
      expect(Validators.requiredText('Gig'), isNull);
    });

    test('amount allows empty, rejects negatives and text', () {
      expect(Validators.amount(''), isNull);
      expect(Validators.amount('2,500'), isNull);
      expect(Validators.amount('-1'), isNotNull);
      expect(Validators.amount('abc'), isNotNull);
    });

    test('server URL must be http(s) with a host', () {
      expect(Validators.url('10.0.2.2:3000'), isNotNull);
      expect(Validators.url('http://10.0.2.2:3000/api'), isNull);
    });
  });
}
