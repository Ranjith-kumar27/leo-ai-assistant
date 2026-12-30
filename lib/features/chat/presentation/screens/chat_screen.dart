import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/router/app_router.dart';
import 'package:leo_ai_assistant/core/utils/date_formatter.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/presentation/controllers/chat_controller.dart';
import 'package:leo_ai_assistant/features/chat/presentation/controllers/voice_controller.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/chat_input_bar.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/conversation_history_sheet.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/leo_avatar.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/message_bubble.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/typing_indicator.dart';
import 'package:leo_ai_assistant/features/settings/presentation/controllers/settings_controller.dart';
import 'package:leo_ai_assistant/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Primary chat experience with Leo, supporting thread history, quick prompts,
/// and inline tool execution links to Tasks & Notes.
class ChatScreen extends ConsumerStatefulWidget {
  const ChatScreen({super.key});

  @override
  ConsumerState<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends ConsumerState<ChatScreen> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: AppConstants.animNormal,
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _openHistorySheet() {
    final chatState = ref.read(chatControllerProvider);
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      builder: (_) => ConversationHistorySheet(
        conversations: chatState.conversations,
        activeConversationId: chatState.activeConversationId,
        onSelect: (id) {
          ref.read(chatControllerProvider.notifier).selectConversation(id);
          _scrollToBottom();
        },
        onDelete: (id) {
          ref.read(chatControllerProvider.notifier).deleteConversation(id);
        },
        onNewChat: () {
          ref.read(chatControllerProvider.notifier).startNewConversation();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final chatState = ref.watch(chatControllerProvider);
    final voiceState = ref.watch(voiceControllerProvider);
    final settings = ref.watch(settingsControllerProvider);
    final messages = chatState.activeMessages;
    final isStreamingBubble =
        messages.isNotEmpty &&
        !messages.last.isUser &&
        messages.last.status == MessageStatus.streaming;
    final showTypingIndicator = chatState.isGenerating && !isStreamingBubble;

    ref.listen<String?>(
      voiceControllerProvider.select((state) => state.errorMessage),
      (previous, next) {
        if (next != null && next != previous) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(next)));
          ref.read(voiceControllerProvider.notifier).clearError();
        }
      },
    );
    ref.listen<int>(
      chatControllerProvider.select((state) => state.activeMessages.length),
      (previous, next) {
        if (next > (previous ?? 0)) {
          _scrollToBottom();
        }
      },
    );
    ref.listen<int>(
      chatControllerProvider.select(
        (state) => state.activeMessages.isEmpty
            ? 0
            : state.activeMessages.last.content.length,
      ),
      (previous, next) {
        if (isStreamingBubble && next > (previous ?? 0)) {
          _scrollToBottom();
        }
      },
    );

    return Scaffold(
      appBar: AppBar(
        titleSpacing: AppConstants.spaceMd,
        title: Row(
          children: <Widget>[
            const LeoAvatar(size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(l10n.appTitle),
                  Text(
                    settings.provider.label,
                    style: Theme.of(context).textTheme.labelSmall,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: <Widget>[
          IconButton(
            tooltip: l10n.chatHistoryTooltip,
            onPressed: _openHistorySheet,
            icon: const Icon(Icons.history_rounded),
          ),
          IconButton(
            tooltip: l10n.chatNewTooltip,
            onPressed: () {
              ref.read(chatControllerProvider.notifier).startNewConversation();
            },
            icon: const Icon(Icons.edit_square),
          ),
        ],
      ),
      body: Column(
        children: <Widget>[
          Expanded(
            child: messages.isEmpty
                ? _EmptyChatView(
                    userName: settings.userName,
                    providerLabel: settings.provider.label,
                    onPromptSelected: (prompt) => ref
                        .read(chatControllerProvider.notifier)
                        .sendMessage(prompt),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(
                      AppConstants.spaceMd,
                      AppConstants.spaceMd,
                      AppConstants.spaceMd,
                      AppConstants.spaceSm,
                    ),
                    itemCount: messages.length + (showTypingIndicator ? 1 : 0),
                    itemBuilder: (context, index) {
                      if (index == messages.length) {
                        return const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: <Widget>[
                              LeoAvatar(size: 30),
                              SizedBox(width: 8),
                              TypingIndicator(),
                            ],
                          ),
                        );
                      }
                      final message = messages[index];
                      return MessageBubble(
                        message: message,
                        isSpeaking: voiceState.isSpeakingMessage(message.id),
                        onSpeakTap: !message.isUser && !message.isError
                            ? () => ref
                                  .read(voiceControllerProvider.notifier)
                                  .toggleSpeakMessage(
                                    messageId: message.id,
                                    text: message.content,
                                  )
                            : null,
                        onActionTap: (actionType) {
                          if (actionType == 'task_created') {
                            context.go(AppRoutes.tasks);
                          } else if (actionType == 'note_created') {
                            context.go(AppRoutes.notes);
                          }
                        },
                      );
                    },
                  ),
          ),
          ChatInputBar(
            isGenerating: chatState.isGenerating,
            isListening: voiceState.isListening,
            onToggleVoice: (onTranscript) => ref
                .read(voiceControllerProvider.notifier)
                .toggleListening(onTranscript: onTranscript),
            onSend: (text) =>
                ref.read(chatControllerProvider.notifier).sendMessage(text),
          ),
        ],
      ),
    );
  }
}

class _EmptyChatView extends StatelessWidget {
  const _EmptyChatView({
    required this.userName,
    required this.providerLabel,
    required this.onPromptSelected,
  });

  final String userName;
  final String providerLabel;
  final ValueChanged<String> onPromptSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final greeting = DateFormatter.greetingForHour(DateTime.now().hour);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppConstants.spaceLg),
      child: Column(
        children: <Widget>[
          const SizedBox(height: AppConstants.spaceLg),
          const LeoAvatar(size: 72, showGlow: true),
          const SizedBox(height: AppConstants.spaceMd),
          Text(
            '$greeting, $userName',
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6),
          Text(
            l10n.chatSubtitle,
            style: theme.textTheme.bodyMedium,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(AppConstants.radiusPill),
              border: Border.all(color: theme.colorScheme.outline),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(
                  Icons.bolt_rounded,
                  size: 14,
                  color: theme.colorScheme.secondary,
                ),
                const SizedBox(width: 4),
                Text(
                  l10n.chatActiveEngine(providerLabel),
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppConstants.spaceLg),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(l10n.chatTryAsking, style: theme.textTheme.labelMedium),
          ),
          const SizedBox(height: 10),
          for (final prompt in AppConstants.starterPrompts) ...<Widget>[
            SizedBox(
              width: double.infinity,
              child: InkWell(
                onTap: () => onPromptSelected(prompt),
                borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppConstants.spaceMd,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surface,
                    borderRadius: BorderRadius.circular(AppConstants.radiusMd),
                    border: Border.all(color: theme.colorScheme.outline),
                  ),
                  child: Row(
                    children: <Widget>[
                      Icon(
                        Icons.auto_awesome_outlined,
                        size: 18,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(prompt, style: theme.textTheme.bodyLarge),
                      ),
                      Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 14,
                        color: theme.textTheme.bodyMedium?.color,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }
}
