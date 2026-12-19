import 'package:flutter/material.dart';

import '../core/constants.dart';

/// Plain row of choice chips for picking the post-event mood.
class MoodPicker extends StatelessWidget {
  const MoodPicker({super.key, required this.value, required this.onChanged});
  final Mood value;
  final ValueChanged<Mood> onChanged;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      children: [
        for (final m in Mood.values)
          ChoiceChip(
            label: Text('${m.emoji} ${m.label}'),
            selected: m == value,
            onSelected: (_) => onChanged(m),
          ),
      ],
    );
  }
}
