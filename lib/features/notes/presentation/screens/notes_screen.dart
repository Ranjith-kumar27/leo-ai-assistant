import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/notes/presentation/controllers/notes_controller.dart';
import 'package:leo_ai_assistant/features/notes/presentation/widgets/note_card.dart';
import 'package:leo_ai_assistant/features/notes/presentation/widgets/note_editor_sheet.dart';
import 'package:material_ui/material_ui.dart';

/// Notes workspace supporting instant search, pinning, tags, and Leo capture.
class NotesScreen extends ConsumerStatefulWidget {
  const NotesScreen({super.key});

  @override
  ConsumerState<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends ConsumerState<NotesScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openEditor({NoteItem? existingNote}) async {
    final draft = await showModalBottomSheet<NoteDraft>(
      context: context,
      isScrollControlled: true,
      builder: (_) => NoteEditorSheet(existingNote: existingNote),
    );
    if (draft == null) return;

    final notifier = ref.read(notesControllerProvider.notifier);
    final result = existingNote == null
        ? await notifier.addNote(
            title: draft.title,
            content: draft.content,
            tags: draft.tags,
          )
        : await notifier.updateNote(
            id: existingNote.id,
            title: draft.title,
            content: draft.content,
            tags: draft.tags,
          );

    if (!mounted) return;
    result.fold(
      onSuccess: (_) {},
      onFailure: (failure) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(failure.message)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notesControllerProvider);
    final notifier = ref.read(notesControllerProvider.notifier);
    final notes = state.filteredItems;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Notes')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openEditor,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New note'),
      ),
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppConstants.spaceMd,
              AppConstants.spaceXs,
              AppConstants.spaceMd,
              AppConstants.spaceSm,
            ),
            child: TextField(
              controller: _searchController,
              onChanged: notifier.setSearchQuery,
              decoration: InputDecoration(
                hintText: 'Search notes or #tags',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: state.searchQuery.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _searchController.clear();
                          notifier.setSearchQuery('');
                        },
                        icon: const Icon(Icons.close_rounded),
                      )
                    : null,
              ),
            ),
          ),
          Expanded(
            child: notes.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppConstants.spaceLg),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Icon(
                            Icons.sticky_note_2_outlined,
                            size: 52,
                            color: theme.colorScheme.primary.withValues(
                              alpha: 0.55,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            state.searchQuery.isNotEmpty
                                ? 'No matching notes'
                                : 'Capture your first note',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Tap "New note" or tell Leo "Save a note about..." in chat.',
                            style: theme.textTheme.bodyMedium,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceSm,
                      AppConstants.spaceMd,
                      96,
                    ),
                    itemCount: notes.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final note = notes[index];
                      return NoteCard(
                        note: note,
                        onTap: () => _openEditor(existingNote: note),
                        onTogglePin: () => notifier.togglePin(note.id),
                        onDelete: () => notifier.deleteNote(note.id),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
