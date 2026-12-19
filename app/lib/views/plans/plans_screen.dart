import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/formatters.dart';
import '../../models/plan.dart';
import '../../viewmodels/plan_view_model.dart';
import '../../widgets/common.dart';
import '../journal/experience_form_screen.dart';
import 'plan_form_screen.dart';

/// Upcoming events as a plain list, with segmented filtering and an
/// action sheet (book / edit / mark attended / delete).
class PlansScreen extends StatelessWidget {
  const PlansScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<PlanViewModel>();
    final items = vm.filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Plans')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-plans',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PlanFormScreen())),
        icon: const Icon(Icons.bookmark_add_rounded),
        label: const Text('Plan'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              child: SegmentedButton<PlanFilter>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: PlanFilter.upcoming, label: Text('All')),
                  ButtonSegment(value: PlanFilter.booked, label: Text('Booked')),
                  ButtonSegment(value: PlanFilter.wishlist, label: Text('Wishlist')),
                  ButtonSegment(value: PlanFilter.past, label: Text('Past')),
                ],
                selected: {vm.filter},
                onSelectionChanged: (s) => vm.setFilter(s.first),
              ),
            ),
          ),
          if (vm.filter != PlanFilter.past && vm.upcomingBudget > 0)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: Row(
                children: [
                  Text('Budgeted for upcoming events: ${Fmt.money(vm.upcomingBudget)}',
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          Expanded(
            child: vm.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? EmptyState(
                        icon: Icons.confirmation_number_outlined,
                        title: vm.filter == PlanFilter.past ? 'No past plans' : 'Nothing planned',
                        message: 'Save concerts, shows and matches you want to catch so you never miss one.',
                      )
                    : RefreshIndicator(
                        onRefresh: () => vm.sync.sync(),
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) => _PlanTile(plan: items[i]),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _PlanTile extends StatelessWidget {
  const _PlanTile({required this.plan});
  final Plan plan;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => _showActions(context, plan),
      isThreeLine: true,
      title: Text(plan.title),
      subtitle: Text('${plan.venue}\n${Fmt.day(plan.eventDate)} · ${Fmt.time(plan.eventDate)}\n'
          '${plan.ticketStatus.label}${plan.budget > 0 ? '  ·  ${Fmt.money(plan.budget)}' : ''}'),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [CountdownText(plan.eventDate), PendingSyncIcon(state: plan.syncState)],
      ),
    );
  }
}

Future<void> _showActions(BuildContext context, Plan plan) {
  final vm = context.read<PlanViewModel>();
  final booked = plan.ticketStatus == TicketStatus.booked;
  return showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: Text(plan.title, style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(Fmt.relativeDays(plan.eventDate)),
          ),
          const Divider(height: 1),
          ListTile(
            leading: Icon(booked ? Icons.bookmark_remove_rounded : Icons.confirmation_number_rounded),
            title: Text(booked ? 'Move back to wishlist' : 'I got tickets!'),
            onTap: () {
              Navigator.pop(sheet);
              vm.toggleBooked(plan);
            },
          ),
          ListTile(
            leading: const Icon(Icons.task_alt_rounded),
            title: const Text('Mark as attended'),
            subtitle: const Text('Moves it into your journal with a rating'),
            onTap: () {
              Navigator.pop(sheet);
              Navigator.push(context, MaterialPageRoute(builder: (_) => ExperienceFormScreen(fromPlan: plan)));
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_rounded),
            title: const Text('Edit plan'),
            onTap: () {
              Navigator.pop(sheet);
              Navigator.push(context, MaterialPageRoute(builder: (_) => PlanFormScreen(existing: plan)));
            },
          ),
          ListTile(
            leading: Icon(Icons.delete_outline_rounded, color: Theme.of(context).colorScheme.error),
            title: Text('Delete', style: TextStyle(color: Theme.of(context).colorScheme.error)),
            onTap: () {
              Navigator.pop(sheet);
              vm.remove(plan.id);
              ScaffoldMessenger.of(context)
                ..hideCurrentSnackBar()
                ..showSnackBar(SnackBar(
                  content: Text('Removed "${plan.title}"'),
                  action: SnackBarAction(label: 'Undo', onPressed: () => vm.restore(plan)),
                ));
            },
          ),
        ],
      ),
    ),
  );
}
