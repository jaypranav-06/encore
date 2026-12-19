import '../core/constants.dart';
import 'syncable.dart';

/// An event the user has attended and logged in their journal.
class Experience implements Syncable<Experience> {
  const Experience({
    required this.id,
    required this.title,
    required this.category,
    required this.venue,
    required this.date,
    required this.rating,
    required this.mood,
    this.spend = 0,
    this.companions = '',
    this.notes = '',
    required this.createdAt,
    required this.updatedAt,
    this.syncState = SyncState.synced,
  });

  @override
  final String id;
  final String title;
  final EventCategory category;
  final String venue;
  final DateTime date;
  final int rating; // 1..5
  final Mood mood;
  final double spend; // LKR
  final String companions;
  final String notes;
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final SyncState syncState;

  Experience copyWith({
    String? title,
    EventCategory? category,
    String? venue,
    DateTime? date,
    int? rating,
    Mood? mood,
    double? spend,
    String? companions,
    String? notes,
    DateTime? updatedAt,
    SyncState? syncState,
  }) =>
      Experience(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        venue: venue ?? this.venue,
        date: date ?? this.date,
        rating: rating ?? this.rating,
        mood: mood ?? this.mood,
        spend: spend ?? this.spend,
        companions: companions ?? this.companions,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        syncState: syncState ?? this.syncState,
      );

  @override
  Experience withSyncState(SyncState state) => copyWith(syncState: state);

  // ---- REST API mapping -------------------------------------------------
  factory Experience.fromJson(Map<String, dynamic> j) => Experience(
        id: j['id'] as String,
        title: j['title'] as String,
        category: EventCategory.fromName(j['category'] as String?),
        venue: j['venue'] as String,
        date: DateTime.parse(j['date'] as String),
        rating: (j['rating'] as num).toInt(),
        mood: Mood.fromName(j['mood'] as String?),
        spend: (j['spend'] as num?)?.toDouble() ?? 0,
        companions: (j['companions'] as String?) ?? '',
        notes: (j['notes'] as String?) ?? '',
        createdAt: DateTime.parse(j['createdAt'] as String),
        updatedAt: DateTime.parse(j['updatedAt'] as String),
      );

  @override
  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'category': category.name,
        'venue': venue,
        'date': date.toUtc().toIso8601String(),
        'rating': rating,
        'mood': mood.name,
        'spend': spend,
        'companions': companions,
        'notes': notes,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  // ---- SQLite mapping ---------------------------------------------------
  factory Experience.fromDb(Map<String, Object?> r) => Experience(
        id: r['id'] as String,
        title: r['title'] as String,
        category: EventCategory.fromName(r['category'] as String?),
        venue: r['venue'] as String,
        date: DateTime.parse(r['date'] as String),
        rating: r['rating'] as int,
        mood: Mood.fromName(r['mood'] as String?),
        spend: (r['spend'] as num).toDouble(),
        companions: r['companions'] as String,
        notes: r['notes'] as String,
        createdAt: DateTime.parse(r['created_at'] as String),
        updatedAt: DateTime.parse(r['updated_at'] as String),
        syncState: SyncState.fromDb(r['sync_state'] as String?),
      );

  @override
  Map<String, Object?> toDb() => {
        'id': id,
        'title': title,
        'category': category.name,
        'venue': venue,
        'date': date.toUtc().toIso8601String(),
        'rating': rating,
        'mood': mood.name,
        'spend': spend,
        'companions': companions,
        'notes': notes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_state': syncState.dbValue,
      };
}
