import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';

/// Repository contract for managing local notes.
abstract interface class NoteRepository {
  List<NoteItem> loadNotes();
  Future<Result<void>> saveNotes(List<NoteItem> notes);
}
