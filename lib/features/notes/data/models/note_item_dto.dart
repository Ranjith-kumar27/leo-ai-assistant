import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';

/// Defensive JSON mapper for [NoteItem].
abstract final class NoteItemDto {
  static Map<String, Object?> toJson(NoteItem note) => <String, Object?>{
    'id': note.id,
    'title': note.title,
    'content': note.content,
    'tags': note.tags,
    'isPinned': note.isPinned,
    'createdAt': note.createdAt.toIso8601String(),
    'updatedAt': note.updatedAt.toIso8601String(),
    'createdByLeo': note.createdByLeo,
  };

  static NoteItem? fromJson(Map<String, Object?> json) {
    final id = json['id'] as String?;
    final title = (json['title'] as String?)?.trim();
    if (id == null || id.isEmpty || title == null || title.isEmpty) {
      return null;
    }
    final createdAt =
        DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
        DateTime.now();
    final updatedAt =
        DateTime.tryParse((json['updatedAt'] as String?) ?? '') ?? createdAt;
    final rawTags = json['tags'];
    final tags = rawTags is List
        ? rawTags
              .whereType<String>()
              .map((tag) => tag.trim())
              .where((tag) => tag.isNotEmpty)
              .toList(growable: false)
        : const <String>[];

    return NoteItem(
      id: id,
      title: title,
      content: (json['content'] as String?) ?? '',
      tags: tags,
      isPinned: json['isPinned'] == true,
      createdAt: createdAt,
      updatedAt: updatedAt,
      createdByLeo: json['createdByLeo'] == true,
    );
  }
}
