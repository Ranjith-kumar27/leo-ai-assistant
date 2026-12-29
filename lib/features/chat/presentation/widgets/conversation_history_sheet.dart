import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:leo_ai_assistant/core/utils/date_formatter.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/conversation.dart';
import 'package:material_ui/material_ui.dart';

/// Modal bottom sheet allowing users to browse, switch, or delete conversations.
class ConversationHistorySheet extends StatelessWidget {
  const ConversationHistorySheet({
    required this.conversations,
    required this.activeConversationId,
    required this.onSelect,
    required this.onDelete,
    required this.onNewChat,
    super.key,
  });

  final List<Conversation> conversations;
  final String? activeConversationId;
  final ValueChanged<String> onSelect;
  final ValueChanged<String> onDelete;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppConstants.spaceMd,
          AppConstants.spaceSm,
          AppConstants.spaceMd,
          AppConstants.spaceMd,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outline,
                borderRadius: BorderRadius.circular(AppConstants.radiusPill),
              ),
            ),
            const SizedBox(height: AppConstants.spaceMd),
            Row(
              children: <Widget>[
                Expanded(
                  child: Text(
                    'Conversations',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                TextButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop();
                    onNewChat();
                  },
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('New chat'),
                ),
              ],
            ),
            const SizedBox(height: AppConstants.spaceSm),
            if (conversations.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  vertical: AppConstants.spaceXl,
                ),
                child: Text(
                  'Your conversation history with Leo will appear here.',
                  style: theme.textTheme.bodyMedium,
                  textAlign: TextAlign.center,
                ),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: conversations.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final conversation = conversations[index];
                    final isActive = conversation.id == activeConversationId;
                    return ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.radiusMd,
                        ),
                        side: BorderSide(
                          color: isActive
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                        ),
                      ),
                      tileColor: isActive
                          ? theme.colorScheme.primary.withValues(alpha: 0.08)
                          : theme.colorScheme.surface,
                      title: Text(
                        conversation.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium,
                      ),
                      subtitle: Text(
                        '${DateFormatter.formatTimestamp(conversation.updatedAt)} · ${conversation.preview}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium,
                      ),
                      trailing: IconButton(
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                        ),
                        color: AppColors.danger.withValues(alpha: 0.85),
                        tooltip: 'Delete conversation',
                        onPressed: () => onDelete(conversation.id),
                      ),
                      onTap: () {
                        Navigator.of(context).pop();
                        onSelect(conversation.id);
                      },
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
