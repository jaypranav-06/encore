import 'package:intl/intl.dart';

class Fmt {
  Fmt._();

  static final _money = NumberFormat.currency(locale: 'en_US', symbol: 'Rs. ', decimalDigits: 0);
  static final _day = DateFormat('EEE, d MMM yyyy');
  static final _short = DateFormat('d MMM');
  static final _time = DateFormat('h:mm a');
  static final _month = DateFormat('MMM');

  static String money(num value) => _money.format(value);
  static String day(DateTime d) => _day.format(d.toLocal());
  static String shortDay(DateTime d) => _short.format(d.toLocal());
  static String time(DateTime d) => _time.format(d.toLocal());
  static String month(DateTime d) => _month.format(d);

  /// "Today", "Tomorrow", "in 5 days", "3 days ago".
  static String relativeDays(DateTime target, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final a = DateTime(n.year, n.month, n.day);
    final t = target.toLocal();
    final b = DateTime(t.year, t.month, t.day);
    final diff = b.difference(a).inDays;
    if (diff == 0) return 'Today';
    if (diff == 1) return 'Tomorrow';
    if (diff == -1) return 'Yesterday';
    return diff > 0 ? 'in $diff days' : '${-diff} days ago';
  }

  static String sinceSync(DateTime? last) {
    if (last == null) return 'Never synced';
    final mins = DateTime.now().difference(last).inMinutes;
    if (mins < 1) return 'Synced just now';
    if (mins < 60) return 'Synced $mins min ago';
    return 'Synced at ${_time.format(last)}';
  }
}
