import '../core/constants.dart';
import 'experience.dart';

/// Aggregates computed from the local journal. Pure and synchronous, so the
/// dashboard and insights screens work fully offline (and it is unit-testable).
class JournalStats {
  const JournalStats({
    required this.total,
    required this.averageRating,
    required this.totalSpend,
    required this.spendThisMonth,
    required this.thisMonthCount,
    required this.byCategory,
    required this.byMood,
    required this.monthlySpend,
    required this.monthlyCount,
  });

  final int total;
  final double averageRating;
  final double totalSpend;
  final double spendThisMonth;
  final int thisMonthCount;
  final Map<EventCategory, int> byCategory;
  final Map<Mood, int> byMood;

  /// Last 6 calendar months, oldest first. Key = first day of month.
  final List<MapEntry<DateTime, double>> monthlySpend;
  final List<MapEntry<DateTime, int>> monthlyCount;

  EventCategory? get favouriteCategory {
    if (byCategory.isEmpty) return null;
    return byCategory.entries.reduce((a, b) => b.value > a.value ? b : a).key;
  }

  double get averageSpend => total == 0 ? 0 : totalSpend / total;

  factory JournalStats.from(List<Experience> items, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final byCategory = <EventCategory, int>{};
    final byMood = <Mood, int>{};
    var ratingSum = 0;
    var spend = 0.0;
    var monthSpend = 0.0;
    var monthCount = 0;

    final months = List.generate(6, (i) => DateTime(n.year, n.month - 5 + i));
    final mSpend = {for (final m in months) m: 0.0};
    final mCount = {for (final m in months) m: 0};

    for (final e in items) {
      final d = e.date.toLocal();
      byCategory[e.category] = (byCategory[e.category] ?? 0) + 1;
      byMood[e.mood] = (byMood[e.mood] ?? 0) + 1;
      ratingSum += e.rating;
      spend += e.spend;
      final key = DateTime(d.year, d.month);
      if (key.year == n.year && key.month == n.month) {
        monthSpend += e.spend;
        monthCount++;
      }
      if (mSpend.containsKey(key)) {
        mSpend[key] = mSpend[key]! + e.spend;
        mCount[key] = mCount[key]! + 1;
      }
    }

    return JournalStats(
      total: items.length,
      averageRating: items.isEmpty ? 0 : ratingSum / items.length,
      totalSpend: spend,
      spendThisMonth: monthSpend,
      thisMonthCount: monthCount,
      byCategory: byCategory,
      byMood: byMood,
      monthlySpend: mSpend.entries.toList(),
      monthlyCount: mCount.entries.toList(),
    );
  }
}
