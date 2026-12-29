import 'package:equatable/equatable.dart';

/// Immutable note domain entity.
final class NoteItem extends Equatable {
  const NoteItem({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    required this.updatedAt,
    this.tags = const <String>[],
    this.isPinned = false,
    this.createdByLeo = false,
  });

  final String id;
  final String title;
  final String content;
  final List<String> tags;
  final bool isPinned;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool createdByLeo;

  NoteItem copyWith({
    String? title,
    String? content,
    List<String>? tags,
    bool? isPinned,
    DateTime? updatedAt,
  }) {
    return NoteItem(
      id: id,
      title: title ?? this.title,
      content: content ?? this.content,
      tags: tags ?? this.tags,
      isPinned: isPinned ?? this.isPinned,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      createdByLeo: createdByLeo,
    );
  }

  @override
  List<Object?> get props => <Object?>[
    id,
    title,
    content,
    tags,
    isPinned,
    createdAt,
    updatedAt,
    createdByLeo,
  ];
}
