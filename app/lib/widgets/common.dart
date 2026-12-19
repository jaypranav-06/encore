import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/formatters.dart';

/// Plain dropdown to filter a list by category ("All" plus every category).
class CategoryFilterBar extends StatelessWidget {
  const CategoryFilterBar({super.key, required this.selected, required this.onSelected});
  final EventCategory? selected;
  final ValueChanged<EventCategory?> onSelected;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonFormField<EventCategory?>(
        key: const Key('category_filter'),
        value: selected,
        decoration: const InputDecoration(labelText: 'Category'),
        items: [
          const DropdownMenuItem(value: null, child: Text('All')),
          for (final c in EventCategory.values) DropdownMenuItem(value: c, child: Text(c.label)),
        ],
        onChanged: onSelected,
      ),
    );
  }
}

/// Plain text countdown to an event: "Today", "Tomorrow", "in 9 days", "Done".
class CountdownText extends StatelessWidget {
  const CountdownText(this.date, {super.key});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final local = date.toLocal();
    final days = DateTime(local.year, local.month, local.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    return Text(days < 0 ? 'Done' : Fmt.relativeDays(date));
  }
}

/// Read-only rating shown as text, e.g. "4 / 5".
class RatingStars extends StatelessWidget {
  const RatingStars(this.rating, {super.key});
  final int rating;

  @override
  Widget build(BuildContext context) => Text('$rating / 5');
}

/// Tap-to-rate row of five stars that works inside a [Form].
class RatingField extends FormField<int> {
  RatingField({super.key, int initialValue = 0, ValueChanged<int>? onChanged})
      : super(
          initialValue: initialValue,
          validator: (v) => (v == null || v < 1) ? 'Please rate the experience' : null,
          builder: (state) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      tooltip: '$i',
                      icon: Icon(
                        i <= (state.value ?? 0) ? Icons.star : Icons.star_border,
                        color: Theme.of(state.context).colorScheme.primary,
                        size: 32,
                      ),
                      onPressed: () {
                        state.didChange(i);
                        onChanged?.call(i);
                      },
                    ),
                ],
              ),
              if (state.hasError)
                Text(state.errorText!, style: TextStyle(color: Theme.of(state.context).colorScheme.error, fontSize: 12)),
            ],
          ),
        );
}

/// Plain message for empty lists.
class EmptyState extends StatelessWidget {
  const EmptyState({super.key, required this.icon, required this.title, required this.message, this.action});
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(message, textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ],
        ),
      ),
    );
  }
}

/// Plain section heading.
class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});
  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
        child: Row(
          children: [
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
            if (trailing != null) trailing!,
          ],
        ),
      );
}

/// Small cloud icon shown on records that have not reached the server yet.
class PendingSyncIcon extends StatelessWidget {
  const PendingSyncIcon({super.key, required this.state});
  final SyncState state;

  @override
  Widget build(BuildContext context) => state.isPending
      ? const Tooltip(
          message: 'Saved on this phone, waiting to sync',
          child: Icon(Icons.cloud_upload_outlined, size: 16),
        )
      : const SizedBox.shrink();
}
