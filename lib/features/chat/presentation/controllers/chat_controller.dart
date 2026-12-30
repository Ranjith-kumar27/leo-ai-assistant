import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/di/providers.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/assistant_action.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';
import 'package:leo_ai_assistant/features/chat/domain/services/ai_assistant_service.dart';
import 'package:leo_ai_assistant/features/chat/presentation/controllers/voice_controller.dart';
import 'package:leo_ai_assistant/features/notes/presentation/controllers/notes_controller.dart';
import 'package:leo_ai_assistant/features/settings/domain/entities/assistant_settings.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/features/tasks/presentation/controllers/tasks_controller.dart';

/// Immutable state snapshot for Leo Chat.
final class ChatState extends Equatable {
  const ChatState({
    required this.conversations,
    required this.activeConversationId,
    this.isGenerating = false,
    this.errorMessage,
  });

  final List<Conversation> conversations;
  final String? activeConversationId;
  final bool isGenerating;
  final String? errorMessage;

  Conversation? get activeConversation {
    if (activeConversationId == null) return null;
    for (final conversation in conversations) {
      if (conversation.id == activeConversationId) return conversation;
    }
    return conversations.isNotEmpty ? conversations.first : null;
  }

  List<ChatMessage> get activeMessages =>
      activeConversation?.messages ?? const <ChatMessage>[];

  ChatState copyWith({
    List<Conversation>? conversations,
    String? activeConversationId,
    bool clearActiveConversation = false,
    bool? isGenerating,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ChatState(
      conversations: conversations ?? this.conversations,
      activeConversationId: clearActiveConversation
          ? null
          : (activeConversationId ?? this.activeConversationId),
      isGenerating: isGenerating ?? this.isGenerating,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => <Object?>[
    conversations,
    activeConversationId,
    isGenerating,
    errorMessage,
  ];
}

/// Orchestrates conversations, AI provider calls, and Leo tool side-effects.
final class ChatController extends Notifier<ChatState> {
  // Tracks the active request sequence so stale async replies are ignored if
  // the user deletes/switches threads mid-flight.
  int _activeRequestToken = 0;

  @override
  ChatState build() {
    final stored = ref.watch(chatRepositoryProvider).loadConversations();
    return ChatState(
      conversations: stored,
      activeConversationId: stored.isNotEmpty ? stored.first.id : null,
    );
  }

  void startNewConversation() {
    _activeRequestToken++;
    state = state.copyWith(
      clearActiveConversation: true,
      isGenerating: false,
      clearError: true,
    );
  }

  void selectConversation(String conversationId) {
    _activeRequestToken++;
    state = state.copyWith(
      activeConversationId: conversationId,
      isGenerating: false,
      clearError: true,
    );
  }

  Future<void> deleteConversation(String conversationId) async {
    final next = state.conversations
        .where((c) => c.id != conversationId)
        .toList(growable: false);
    final nextActive = state.activeConversationId == conversationId
        ? (next.isNotEmpty ? next.first.id : null)
        : state.activeConversationId;
    state = state.copyWith(
      conversations: next,
      activeConversationId: nextActive,
      clearActiveConversation: nextActive == null,
      clearError: true,
    );
    await ref.read(chatRepositoryProvider).saveConversations(next);
  }

  void clearError() {
    state = state.copyWith(clearError: true);
  }

  Future<void> sendMessage(String rawText) async {
    final text = rawText.trim();
    if (text.isEmpty || state.isGenerating) return;

    if (text.length > AppConstants.maxMessageLength) {
      state = state.copyWith(
        errorMessage:
            'Messages are limited to ${AppConstants.maxMessageLength} characters.',
      );
      return;
    }

    final now = ref.read(clockProvider)();
    final idGen = ref.read(idGeneratorProvider);
    final settings = ref.read(settingsControllerProvider);
    final requestToken = ++_activeRequestToken;

    // Ensure there is an active conversation thread.
    Conversation conversation;
    final currentActive = state.activeConversation;
    if (currentActive == null) {
      conversation = Conversation(
        id: idGen.nextId(),
        title: _deriveTitle(text),
        messages: const <ChatMessage>[],
        createdAt: now,
        updatedAt: now,
      );
    } else {
      conversation = currentActive;
    }

    final userMessage = ChatMessage(
      id: idGen.nextId(),
      role: MessageRole.user,
      content: text,
      createdAt: now,
    );

    final priorHistory = conversation.messages;
    final updatedWithUser = conversation.copyWith(
      title: conversation.messages.isEmpty
          ? _deriveTitle(text)
          : conversation.title,
      messages: <ChatMessage>[...conversation.messages, userMessage],
      updatedAt: now,
    );

    state = state.copyWith(
      conversations: _upsertConversation(updatedWithUser),
      activeConversationId: updatedWithUser.id,
      isGenerating: true,
      clearError: true,
    );
    await ref
        .read(chatRepositoryProvider)
        .saveConversations(state.conversations);

    // Resolve API key from encrypted storage if needed.
    String? apiKey;
    if (settings.provider.requiresApiKey) {
      final keyResult = await ref
          .read(settingsControllerProvider.notifier)
          .readApiKey(settings.provider);
      apiKey = keyResult.valueOrNull;
    }

    if (requestToken != _activeRequestToken) return;

    final context = AssistantContext(
      userName: settings.userName,
      history: priorHistory,
      tasks: ref.read(tasksControllerProvider).items,
      notes: ref.read(notesControllerProvider).items,
      now: ref.read(clockProvider)(),
      apiKey: apiKey,
      model: switch (settings.provider) {
        AiProvider.gemini => settings.geminiModel,
        AiProvider.openAi => settings.openAiModel,
        AiProvider.leoLocal => null,
      },
    );

    final service = ref.read(aiServiceResolverProvider)(settings.provider);
    if (settings.streamResponses && service is StreamingAiAssistantService) {
      final assistantMessageId = idGen.nextId();
      final streamingProviderLabel = settings.provider.label;
      final buffer = StringBuffer();
      AssistantReply? completedReply;

      await for (final event in service.streamReply(
        prompt: text,
        context: context,
      )) {
        if (requestToken != _activeRequestToken) return;

        final failed = event.fold<bool>(
          onSuccess: (streamEvent) {
            switch (streamEvent) {
              case AssistantStreamDelta(:final textChunk):
                buffer.write(textChunk);
                final partialMessage = ChatMessage(
                  id: assistantMessageId,
                  role: MessageRole.assistant,
                  content: buffer.toString(),
                  createdAt: ref.read(clockProvider)(),
                  status: MessageStatus.streaming,
                  providerLabel: streamingProviderLabel,
                );
                final partialConversation = updatedWithUser.copyWith(
                  messages: <ChatMessage>[
                    ...updatedWithUser.messages,
                    partialMessage,
                  ],
                  updatedAt: partialMessage.createdAt,
                );
                state = state.copyWith(
                  conversations: _upsertConversation(partialConversation),
                  activeConversationId: partialConversation.id,
                  isGenerating: true,
                  clearError: true,
                );
              case AssistantStreamCompleted(:final reply):
                buffer
                  ..clear()
                  ..write(reply.text);
                completedReply = reply;
            }
            return false;
          },
          onFailure: (failure) {
            final replyTime = ref.read(clockProvider)();
            final errorMessage = ChatMessage(
              id: assistantMessageId,
              role: MessageRole.assistant,
              content: failure.message,
              createdAt: replyTime,
              status: MessageStatus.error,
              providerLabel: streamingProviderLabel,
            );
            final failedConversation = updatedWithUser.copyWith(
              messages: <ChatMessage>[
                ...updatedWithUser.messages,
                errorMessage,
              ],
              updatedAt: replyTime,
            );
            state = state.copyWith(
              conversations: _upsertConversation(failedConversation),
              activeConversationId: failedConversation.id,
              isGenerating: false,
              errorMessage: errorMessage.content,
            );
            return true;
          },
        );
        if (failed) {
          await ref
              .read(chatRepositoryProvider)
              .saveConversations(state.conversations);
          return;
        }
      }

      if (requestToken != _activeRequestToken) return;

      final reply = completedReply;
      if (reply != null) {
        final replyTime = ref.read(clockProvider)();
        final badges = settings.autoCreateActions
            ? await _executeActions(reply.actions)
            : const <ExecutedActionBadge>[];
        if (requestToken != _activeRequestToken) return;
        final assistantMessage = ChatMessage(
          id: assistantMessageId,
          role: MessageRole.assistant,
          content: reply.text,
          createdAt: replyTime,
          providerLabel: reply.providerLabel,
          actionBadges: badges,
        );
        final finalizedConversation = updatedWithUser.copyWith(
          messages: <ChatMessage>[
            ...updatedWithUser.messages,
            assistantMessage,
          ],
          updatedAt: replyTime,
        );
        state = state.copyWith(
          conversations: _upsertConversation(finalizedConversation),
          activeConversationId: finalizedConversation.id,
          isGenerating: false,
          clearError: true,
        );
        await ref
            .read(chatRepositoryProvider)
            .saveConversations(state.conversations);
        if (settings.autoSpeakReplies) {
          unawaited(
            ref
                .read(voiceControllerProvider.notifier)
                .speakMessage(
                  messageId: assistantMessage.id,
                  text: assistantMessage.content,
                ),
          );
        }
      }
      return;
    }

    final result = await service.generateReply(prompt: text, context: context);

    // Guard against stale async completion after switching/deleting thread.
    if (requestToken != _activeRequestToken) return;

    final replyTime = ref.read(clockProvider)();
    final assistantMessage = await result.fold<Future<ChatMessage>>(
      onSuccess: (reply) async {
        final badges = settings.autoCreateActions
            ? await _executeActions(reply.actions)
            : const <ExecutedActionBadge>[];
        return ChatMessage(
          id: idGen.nextId(),
          role: MessageRole.assistant,
          content: reply.text,
          createdAt: replyTime,
          providerLabel: reply.providerLabel,
          actionBadges: badges,
        );
      },
      onFailure: (failure) async {
        return ChatMessage(
          id: idGen.nextId(),
          role: MessageRole.assistant,
          content: failure.message,
          createdAt: replyTime,
          status: MessageStatus.error,
          providerLabel: settings.provider.label,
        );
      },
    );

    final finalizedConversation = updatedWithUser.copyWith(
      messages: <ChatMessage>[...updatedWithUser.messages, assistantMessage],
      updatedAt: replyTime,
    );

    state = state.copyWith(
      conversations: _upsertConversation(finalizedConversation),
      activeConversationId: finalizedConversation.id,
      isGenerating: false,
      errorMessage: assistantMessage.isError ? assistantMessage.content : null,
      clearError: !assistantMessage.isError,
    );
    await ref
        .read(chatRepositoryProvider)
        .saveConversations(state.conversations);
    if (settings.autoSpeakReplies && !assistantMessage.isError) {
      unawaited(
        ref
            .read(voiceControllerProvider.notifier)
            .speakMessage(
              messageId: assistantMessage.id,
              text: assistantMessage.content,
            ),
      );
    }
  }

  Future<List<ExecutedActionBadge>> _executeActions(
    List<AssistantAction> actions,
  ) async {
    final badges = <ExecutedActionBadge>[];
    for (final action in actions) {
      switch (action) {
        case CreateTaskAction():
          final result = await ref
              .read(tasksControllerProvider.notifier)
              .addTask(
                title: action.title,
                priority: action.priority,
                dueDate: action.dueDate,
                notes: action.notes,
                createdByLeo: true,
              );
          result.fold(
            onSuccess: (task) => badges.add(
              ExecutedActionBadge(
                type: 'task_created',
                label: 'Task added: ${task.title}',
                targetId: task.id,
              ),
            ),
            onFailure: (_) {},
          );
        case CreateNoteAction():
          final result = await ref
              .read(notesControllerProvider.notifier)
              .addNote(
                title: action.title,
                content: action.content,
                tags: action.tags,
                createdByLeo: true,
              );
          result.fold(
            onSuccess: (note) => badges.add(
              ExecutedActionBadge(
                type: 'note_created',
                label: 'Note saved: ${note.title}',
                targetId: note.id,
              ),
            ),
            onFailure: (_) {},
          );
      }
    }
    return badges;
  }

  List<Conversation> _upsertConversation(Conversation conversation) {
    final others = state.conversations
        .where((item) => item.id != conversation.id)
        .toList();
    return <Conversation>[conversation, ...others];
  }

  String _deriveTitle(String firstPrompt) {
    final singleLine = firstPrompt.replaceAll('\n', ' ').trim();
    if (singleLine.length <= 36) return singleLine;
    return '${singleLine.substring(0, 36).trim()}...';
  }
}

final chatControllerProvider = NotifierProvider<ChatController, ChatState>(
  ChatController.new,
);
