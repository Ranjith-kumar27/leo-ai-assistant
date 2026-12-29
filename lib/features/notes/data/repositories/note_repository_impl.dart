import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/errors/app_exception.dart';
import 'package:leo_ai_assistant/core/errors/failure.dart';
import 'package:leo_ai_assistant/core/result/result.dart';
import 'package:leo_ai_assistant/core/storage/local_storage.dart';
import 'package:leo_ai_assistant/features/notes/data/models/note_item_dto.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/notes/domain/repositories/note_repository.dart';

/// Local persistence implementation of [NoteRepository].
final class NoteRepositoryImpl implements NoteRepository {
  NoteRepositoryImpl({required this._localStorage});

  final LocalStorage _localStorage;

  @override
  List<NoteItem> loadNotes() {
    final raw = _localStorage.getJsonList(AppConstants.keyNotes);
    return raw
        .map(NoteItemDto.fromJson)
        .whereType<NoteItem>()
        .toList(growable: false);
  }

  @override
  Future<Result<void>> saveNotes(List<NoteItem> notes) async {
    try {
      final encoded = notes.map(NoteItemDto.toJson).toList(growable: false);
      await _localStorage.setJsonList(AppConstants.keyNotes, encoded);
      return const Success<void>(null);
    } on StorageException catch (error) {
      return Err<void>(StorageFailure(message: error.message));
    } catch (_) {
      return const Err<void>(
        UnexpectedFailure(message: 'Could not save notes.'),
      );
    }
  }
}
