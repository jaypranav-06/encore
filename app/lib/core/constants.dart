import 'package:flutter/material.dart';

/// Kinds of live experience the user can log or plan.
/// Each value carries its label, icon and accent colour so the whole UI
/// (chips, cards, charts) stays visually consistent.
enum EventCategory {
  concert('Concert', Icons.music_note_rounded, Color(0xFF1565C0)),
  movie('Movie', Icons.movie_creation_rounded, Color(0xFF1565C0)),
  theatre('Theatre', Icons.theater_comedy_rounded, Color(0xFF1565C0)),
  sports('Sports', Icons.sports_cricket_rounded, Color(0xFF1565C0)),
  festival('Festival', Icons.celebration_rounded, Color(0xFF1565C0)),
  comedy('Comedy', Icons.sentiment_very_satisfied_rounded, Color(0xFF1565C0)),
  exhibition('Exhibition', Icons.palette_rounded, Color(0xFF1565C0)),
  other('Other', Icons.local_activity_rounded, Color(0xFF1565C0));

  const EventCategory(this.label, this.icon, this.color);
  final String label;
  final IconData icon;
  final Color color;

  static EventCategory fromName(String? name) =>
      values.firstWhere((c) => c.name == name, orElse: () => EventCategory.other);
}

/// How the user felt after the experience ("vibe").
enum Mood {
  ecstatic('Ecstatic', '🤩'),
  happy('Happy', '😊'),
  chill('Chill', '😌'),
  meh('Meh', '😐'),
  disappointed('Let down', '😞');

  const Mood(this.label, this.emoji);
  final String label;
  final String emoji;

  static Mood fromName(String? name) =>
      values.firstWhere((m) => m.name == name, orElse: () => Mood.happy);
}

/// Booking state of a planned event.
enum TicketStatus {
  wishlist('Wishlist', Icons.bookmark_border_rounded),
  booked('Booked', Icons.confirmation_number_rounded);

  const TicketStatus(this.label, this.icon);
  final String label;
  final IconData icon;

  static TicketStatus fromName(String? name) =>
      values.firstWhere((t) => t.name == name, orElse: () => TicketStatus.wishlist);
}

/// Local sync state of a record (stored in the `sync_state` column).
enum SyncState {
  synced('synced'),
  pendingCreate('pending_create'),
  pendingUpdate('pending_update'),
  pendingDelete('pending_delete');

  const SyncState(this.dbValue);
  final String dbValue;

  bool get isPending => this != SyncState.synced;

  static SyncState fromDb(String? value) =>
      values.firstWhere((s) => s.dbValue == value, orElse: () => SyncState.synced);
}

class AppConstants {
  AppConstants._();

  /// 10.0.2.2 is the host machine as seen from the Android emulator.
  static const defaultBaseUrl = 'http://10.0.2.2:3000/api';
  static const requestTimeout = Duration(seconds: 10);
  static const autoSyncInterval = Duration(seconds: 45);
}
