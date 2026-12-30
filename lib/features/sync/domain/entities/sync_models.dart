import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:leo_ai_assistant/features/chat/data/models/conversation_dto.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';
import 'package:leo_ai_assistant/features/notes/data/models/note_item_dto.dart';
import 'package:leo_ai_assistant/features/notes/domain/entities/note_item.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/tasks/data/models/task_item_dto.dart';
import 'package:leo_ai_assistant/features/tasks/domain/entities/task_item.dart';

/// Authenticated AES-256-GCM ciphertext envelope safe to store on any cloud
/// backend or export as a portable backup string.
final class EncryptedEnvelope extends Equatable {
  const EncryptedEnvelope({
    required this.version,
    required this.kdfIterations,
    required this.saltB64,
    required this.nonceB64,
    required this.ciphertextB64,
    required this.macB64,
    required this.updatedAt,
  });

  static const int currentVersion = 1;

  final int version;
  final int kdfIterations;
  final String saltB64;
  final String nonceB64;
  final String ciphertextB64;
  final String macB64;
  final DateTime updatedAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'version': version,
    'kdfIterations': kdfIterations,
    'saltB64': saltB64,
    'nonceB64': nonceB64,
    'ciphertextB64': ciphertextB64,
    'macB64': macB64,
    'updatedAt': updatedAt.toUtc().toIso8601String(),
  };

  String toJsonString() => jsonEncode(toJson());

  factory EncryptedEnvelope.fromJson(Map<String, Object?> json) {
    final version = (json['version'] as num?)?.toInt() ?? 0;
    final kdfIterations = (json['kdfIterations'] as num?)?.toInt() ?? 0;
    final saltB64 = json['saltB64'] as String?;
    final nonceB64 = json['nonceB64'] as String?;
    final ciphertextB64 = json['ciphertextB64'] as String?;
    final macB64 = json['macB64'] as String?;
    final updatedRaw = json['updatedAt'] as String?;

    if (version != currentVersion ||
        kdfIterations <= 0 ||
        saltB64 == null ||
        nonceB64 == null ||
        ciphertextB64 == null ||
        macB64 == null ||
        updatedRaw == null) {
      throw const FormatException('Invalid encrypted Leo sync envelope.');
    }

    return EncryptedEnvelope(
      version: version,
      kdfIterations: kdfIterations,
      saltB64: saltB64,
      nonceB64: nonceB64,
      ciphertextB64: ciphertextB64,
      macB64: macB64,
      updatedAt: DateTime.parse(updatedRaw).toUtc(),
    );
  }

  factory EncryptedEnvelope.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Encrypted backup must be a JSON object.');
    }
    return EncryptedEnvelope.fromJson(decoded.cast<String, Object?>());
  }

  @override
  List<Object?> get props => <Object?>[
    version,
    kdfIterations,
    saltB64,
    nonceB64,
    ciphertextB64,
    macB64,
    updatedAt,
  ];
}

/// Plaintext payload encrypted locally before upload/export. Never includes
/// provider API keys, sync passphrases, or auth tokens.
final class SyncSnapshot {
  const SyncSnapshot({
    required this.tasks,
    required this.notes,
    required this.conversations,
    required this.settings,
    required this.exportedAt,
  });

  final List<TaskItem> tasks;
  final List<NoteItem> notes;
  final List<Conversation> conversations;
  final AssistantSettings settings;
  final DateTime exportedAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'schema': 1,
    'exportedAt': exportedAt.toUtc().toIso8601String(),
    'tasks': tasks.map(TaskItemDto.toJson).toList(growable: false),
    'notes': notes.map(NoteItemDto.toJson).toList(growable: false),
    'conversations': conversations
        .map(ConversationDto.toJson)
        .toList(growable: false),
    'settings': settings.toJson(),
  };

  String toJsonString() => jsonEncode(toJson());

  factory SyncSnapshot.fromJsonString(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw const FormatException('Invalid decrypted Leo snapshot.');
    }
    final map = decoded.cast<String, Object?>();
    final rawTasks = map['tasks'];
    final rawNotes = map['notes'];
    final rawConvos = map['conversations'];
    final rawSettings = map['settings'];

    return SyncSnapshot(
      tasks: rawTasks is List
          ? rawTasks
                .whereType<Map<Object?, Object?>>()
                .map(
                  (item) => TaskItemDto.fromJson(item.cast<String, Object?>()),
                )
                .whereType<TaskItem>()
                .toList(growable: false)
          : const <TaskItem>[],
      notes: rawNotes is List
          ? rawNotes
                .whereType<Map<Object?, Object?>>()
                .map(
                  (item) => NoteItemDto.fromJson(item.cast<String, Object?>()),
                )
                .whereType<NoteItem>()
                .toList(growable: false)
          : const <NoteItem>[],
      conversations: rawConvos is List
          ? rawConvos
                .whereType<Map<Object?, Object?>>()
                .map(
                  (item) =>
                      ConversationDto.fromJson(item.cast<String, Object?>()),
                )
                .whereType<Conversation>()
                .toList(growable: false)
          : const <Conversation>[],
      settings: rawSettings is Map
          ? AssistantSettings.fromJson(rawSettings.cast<String, Object?>())
          : const AssistantSettings(),
      exportedAt:
          DateTime.tryParse(map['exportedAt'] as String? ?? '')?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

/// Persisted non-secret sync status metadata.
final class SyncMetadata extends Equatable {
  const SyncMetadata({this.signedInEmail, this.lastSyncedAt});

  final String? signedInEmail;
  final DateTime? lastSyncedAt;

  Map<String, Object?> toJson() => <String, Object?>{
    'signedInEmail': signedInEmail,
    'lastSyncedAt': lastSyncedAt?.toUtc().toIso8601String(),
  };

  factory SyncMetadata.fromJson(Map<String, Object?> json) => SyncMetadata(
    signedInEmail: json['signedInEmail'] as String?,
    lastSyncedAt: DateTime.tryParse(json['lastSyncedAt'] as String? ?? '')
        ?.toUtc(),
  );

  @override
  List<Object?> get props => <Object?>[signedInEmail, lastSyncedAt];
}
