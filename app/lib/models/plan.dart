import '../core/constants.dart';
import 'syncable.dart';

/// An upcoming event the user wants to attend (wishlist) or has tickets for (booked).
class Plan implements Syncable<Plan> {
  const Plan({
    required this.id,
    required this.title,
    required this.category,
    required this.venue,
    required this.eventDate,
    this.budget = 0,
    this.ticketStatus = TicketStatus.wishlist,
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
  final DateTime eventDate;
  final double budget;
  final TicketStatus ticketStatus;
  final String notes;
  final DateTime createdAt;
  @override
  final DateTime updatedAt;
  @override
  final SyncState syncState;

  bool isPast([DateTime? now]) => eventDate.isBefore(now ?? DateTime.now());

  Plan copyWith({
    String? title,
    EventCategory? category,
    String? venue,
    DateTime? eventDate,
    double? budget,
    TicketStatus? ticketStatus,
    String? notes,
    DateTime? updatedAt,
    SyncState? syncState,
  }) =>
      Plan(
        id: id,
        title: title ?? this.title,
        category: category ?? this.category,
        venue: venue ?? this.venue,
        eventDate: eventDate ?? this.eventDate,
        budget: budget ?? this.budget,
        ticketStatus: ticketStatus ?? this.ticketStatus,
        notes: notes ?? this.notes,
        createdAt: createdAt,
        updatedAt: updatedAt ?? this.updatedAt,
        syncState: syncState ?? this.syncState,
      );

  @override
  Plan withSyncState(SyncState state) => copyWith(syncState: state);

  factory Plan.fromJson(Map<String, dynamic> j) => Plan(
        id: j['id'] as String,
        title: j['title'] as String,
        category: EventCategory.fromName(j['category'] as String?),
        venue: j['venue'] as String,
        eventDate: DateTime.parse(j['eventDate'] as String),
        budget: (j['budget'] as num?)?.toDouble() ?? 0,
        ticketStatus: TicketStatus.fromName(j['ticketStatus'] as String?),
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
        'eventDate': eventDate.toUtc().toIso8601String(),
        'budget': budget,
        'ticketStatus': ticketStatus.name,
        'notes': notes,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'updatedAt': updatedAt.toUtc().toIso8601String(),
      };

  factory Plan.fromDb(Map<String, Object?> r) => Plan(
        id: r['id'] as String,
        title: r['title'] as String,
        category: EventCategory.fromName(r['category'] as String?),
        venue: r['venue'] as String,
        eventDate: DateTime.parse(r['event_date'] as String),
        budget: (r['budget'] as num).toDouble(),
        ticketStatus: TicketStatus.fromName(r['ticket_status'] as String?),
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
        'event_date': eventDate.toUtc().toIso8601String(),
        'budget': budget,
        'ticket_status': ticketStatus.name,
        'notes': notes,
        'created_at': createdAt.toUtc().toIso8601String(),
        'updated_at': updatedAt.toUtc().toIso8601String(),
        'sync_state': syncState.dbValue,
      };
}
