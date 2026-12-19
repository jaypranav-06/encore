import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../viewmodels/experience_view_model.dart';
import '../../widgets/common.dart';

/// Simple statistics computed locally from the journal (works offline).
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExperienceViewModel>();
    final s = vm.stats;

    if (!vm.isLoading && s.total == 0) {
      return Scaffold(
        appBar: AppBar(title: const Text('Insights')),
        body: const EmptyState(
          icon: Icons.insights,
          title: 'No insights yet',
          message: 'Log a few experiences and your totals will appear here.',
        ),
      );
    }

    final fav = s.favouriteCategory;
    final sortedCats = s.byCategory.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListView(
        children: [
          const SectionHeader('Totals'),
          _Row('Experiences logged', '${s.total}'),
          _Row('Average rating', '${s.averageRating.toStringAsFixed(1)} / 5'),
          _Row('Average spend per outing', Fmt.money(s.averageSpend)),
          if (fav != null) _Row('Favourite category', '${fav.label} (${s.byCategory[fav]} of ${s.total})'),
          const SectionHeader('Last 6 months'),
          for (var i = 0; i < s.monthlySpend.length; i++)
            _Row(Fmt.month(s.monthlySpend[i].key),
                '${s.monthlyCount[i].value} ${s.monthlyCount[i].value == 1 ? 'outing' : 'outings'} · ${Fmt.money(s.monthlySpend[i].value)}'),
          const SectionHeader('By category'),
          for (final entry in sortedCats) _Row(entry.key.label, '${entry.value}'),
          const SectionHeader('Moods'),
          for (final m in Mood.values) _Row('${m.emoji} ${m.label}', '${s.byMood[m] ?? 0}'),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          ListTile(dense: true, title: Text(label), trailing: Text(value, style: const TextStyle(fontWeight: FontWeight.bold))),
          const Divider(height: 1),
        ],
      );
}
