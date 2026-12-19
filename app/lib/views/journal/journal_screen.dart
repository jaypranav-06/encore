import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/experience_view_model.dart';
import '../../widgets/common.dart';
import '../../widgets/experience_card.dart';
import 'experience_detail_screen.dart';
import 'experience_form_screen.dart';

/// Plain list with live search, a category dropdown, and swipe-to-delete with undo.
class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ExperienceViewModel>();
    final items = vm.filtered;

    return Scaffold(
      appBar: AppBar(title: const Text('Journal')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'fab-journal',
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ExperienceFormScreen())),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Log'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: TextField(
              key: const Key('journal_search'),
              controller: _search,
              onChanged: vm.setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Search title, venue, friends, notes',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: vm.query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () {
                          _search.clear();
                          vm.setQuery('');
                        },
                      ),
              ),
            ),
          ),
          CategoryFilterBar(selected: vm.category, onSelected: vm.setCategory),
          const SizedBox(height: 8),
          Expanded(
            child: vm.isLoading
                ? const Center(child: CircularProgressIndicator())
                : items.isEmpty
                    ? EmptyState(
                        icon: vm.items.isEmpty ? Icons.auto_stories_rounded : Icons.search_off_rounded,
                        title: vm.items.isEmpty ? 'Your journal is empty' : 'No matches',
                        message: vm.items.isEmpty
                            ? 'Every concert, film and match you log shows up here.'
                            : 'Try a different word or category.',
                      )
                    : RefreshIndicator(
                        onRefresh: () => vm.sync.sync(),
                        child: ListView.separated(
                          padding: const EdgeInsets.only(bottom: 96),
                          itemCount: items.length,
                          separatorBuilder: (_, _) => const Divider(height: 1),
                          itemBuilder: (context, i) {
                            final e = items[i];
                            return Dismissible(
                              key: ValueKey(e.id),
                              direction: DismissDirection.endToStart,
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                color: Theme.of(context).colorScheme.errorContainer,
                                child: Icon(Icons.delete, color: Theme.of(context).colorScheme.onErrorContainer),
                              ),
                              onDismissed: (_) {
                                vm.remove(e.id);
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(SnackBar(
                                    content: Text('Deleted "${e.title}"'),
                                    action: SnackBarAction(label: 'Undo', onPressed: () => vm.restore(e)),
                                  ));
                              },
                              child: ExperienceCard(
                                experience: e,
                                onTap: () => Navigator.push(
                                  context,
                                  MaterialPageRoute(builder: (_) => ExperienceDetailScreen(experienceId: e.id)),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}
