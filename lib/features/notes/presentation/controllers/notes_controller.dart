import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';

/// Immutable state snapshot for the Notes feature.
final class NotesState extends Equatable {
  const NotesState({required this.items, this.searchQuery = ''});

  final List<NoteItem> items;
  final String searchQuery;

  List<NoteItem> get filteredItems {
    final query = searchQuery.trim().toLowerCase();
    final filtered = query.isEmpty
        ? [...items]
        : items.where((note) {
            return note.title.toLowerCase().contains(query) ||
                note.content.toLowerCase().contains(query) ||
                note.tags.any((tag) => tag.toLowerCase().contains(query));
          }).toList();

    filtered.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return filtered;
  }

  NotesState copyWith({List<NoteItem>? items, String? searchQuery}) {
    return NotesState(
      items: items ?? this.items,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }

  @override
  List<Object?> get props => <Object?>[items, searchQuery];
}

/// Manages note CRUD, pinning, search filtering, and local persistence.
final class NotesController extends Notifier<NotesState> {
  @override
  NotesState build() {
    final initial = ref.watch(noteRepositoryProvider).loadNotes();
    return NotesState(items: initial);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }

  Future<Result<NoteItem>> addNote({
    required String title,
    required String content,
    List<String> tags = const <String>[],
    bool isPinned = false,
    bool createdByLeo = false,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return const Err<NoteItem>(
        ValidationFailure(message: 'Note title cannot be empty.'),
      );
    }
    if (trimmedTitle.length > AppConstants.maxNoteTitleLength) {
      return const Err<NoteItem>(
        ValidationFailure(
          message:
              'Note title must be ${AppConstants.maxNoteTitleLength} characters or fewer.',
        ),
      );
    }

    final now = ref.read(clockProvider)();
    final note = NoteItem(
      id: ref.read(idGeneratorProvider).nextId(),
      title: trimmedTitle,
      content: content.trim(),
      tags: _normalizeTags(tags),
      isPinned: isPinned,
      createdAt: now,
      updatedAt: now,
      createdByLeo: createdByLeo,
    );

    final nextList = <NoteItem>[note, ...state.items];
    final result = await _persist(nextList);
    return result.map((_) => note);
  }

  Future<Result<void>> updateNote({
    required String id,
    required String title,
    required String content,
    List<String>? tags,
  }) async {
    final trimmedTitle = title.trim();
    if (trimmedTitle.isEmpty) {
      return const Err<void>(
        ValidationFailure(message: 'Note title cannot be empty.'),
      );
    }
    final now = ref.read(clockProvider)();
    final nextList = state.items
        .map((note) {
          if (note.id != id) return note;
          return note.copyWith(
            title: trimmedTitle,
            content: content.trim(),
            tags: tags != null ? _normalizeTags(tags) : note.tags,
            updatedAt: now,
          );
        })
        .toList(growable: false);
    return _persist(nextList);
  }

  Future<Result<void>> togglePin(String id) {
    final now = ref.read(clockProvider)();
    final nextList = state.items
        .map((note) {
          if (note.id != id) return note;
          return note.copyWith(isPinned: !note.isPinned, updatedAt: now);
        })
        .toList(growable: false);
    return _persist(nextList);
  }

  Future<Result<void>> deleteNote(String id) {
    final nextList = state.items
        .where((note) => note.id != id)
        .toList(growable: false);
    return _persist(nextList);
  }

  List<String> _normalizeTags(List<String> raw) {
    final unique = <String>{};
    for (final tag in raw) {
      final clean = tag.trim().toLowerCase().replaceAll('#', '');
      if (clean.isNotEmpty) unique.add(clean);
    }
    return unique.take(6).toList(growable: false);
  }

  Future<Result<void>> _persist(List<NoteItem> nextItems) async {
    final previous = state;
    state = state.copyWith(items: nextItems);
    final result = await ref.read(noteRepositoryProvider).saveNotes(nextItems);
    if (result.isFailure) {
      state = previous;
    }
    return result;
  }
}

final notesControllerProvider = NotifierProvider<NotesController, NotesState>(
  NotesController.new,
);
