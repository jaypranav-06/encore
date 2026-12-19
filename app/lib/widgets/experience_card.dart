import 'package:flutter/material.dart';

import '../core/formatters.dart';
import '../models/experience.dart';
import 'common.dart';

/// One journal entry as a plain list row.
class ExperienceCard extends StatelessWidget {
  const ExperienceCard({super.key, required this.experience, this.onTap});
  final Experience experience;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final e = experience;
    return ListTile(
      onTap: onTap,
      title: Text(e.title),
      subtitle: Text('${e.venue} · ${Fmt.shortDay(e.date)}\n${e.rating} / 5  ${e.mood.emoji}'
          '${e.spend > 0 ? '  ·  ${Fmt.money(e.spend)}' : ''}'),
      isThreeLine: true,
      trailing: PendingSyncIcon(state: e.syncState),
    );
  }
}
