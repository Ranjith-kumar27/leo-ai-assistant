import 'package:flutter/services.dart';
import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:leo_ai_assistant/core/utils/date_formatter.dart';
import 'package:leo_ai_assistant/features/chat/domain/entities/chat_message.dart';
import 'package:leo_ai_assistant/features/chat/presentation/widgets/leo_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// Displays a single user or Leo assistant message with rich inline bold text,
/// executed action badges, error styling, and copy-to-clipboard support.
class MessageBubble extends StatelessWidget {
  const MessageBubble({
    required this.message,
    this.onActionTap,
    this.isSpeaking = false,
    this.onSpeakTap,
    super.key,
  });

  final ChatMessage message;
  final void Function(String actionType)? onActionTap;
  final bool isSpeaking;
  final VoidCallback? onSpeakTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isUser = message.isUser;

    final bubbleColor = isUser
        ? theme.colorScheme.primary
        : message.isError
        ? AppColors.danger.withValues(alpha: 0.12)
        : theme.colorScheme.surface;

    final textColor = isUser
        ? theme.colorScheme.onPrimary
        : message.isError
        ? AppColors.danger
        : theme.colorScheme.onSurface;

    final borderColor = isUser
        ? Colors.transparent
        : message.isError
        ? AppColors.danger.withValues(alpha: 0.45)
        : theme.colorScheme.outline;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        mainAxisAlignment: isUser
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          if (!isUser) ...<Widget>[
            const LeoAvatar(size: 30),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Column(
              crossAxisAlignment: isUser
                  ? CrossAxisAlignment.end
                  : CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: bubbleColor,
                    border: Border.all(color: borderColor),
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(AppConstants.radiusMd),
                      topRight: const Radius.circular(AppConstants.radiusMd),
                      bottomLeft: Radius.circular(
                        isUser ? AppConstants.radiusMd : 4,
                      ),
                      bottomRight: Radius.circular(
                        isUser ? 4 : AppConstants.radiusMd,
                      ),
                    ),
                  ),
                  child: _FormattedMessageText(
                    text: message.content,
                    baseStyle: theme.textTheme.bodyLarge!.copyWith(
                      color: textColor,
                    ),
                  ),
                ),
                if (message.actionBadges.isNotEmpty) ...<Widget>[
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: message.actionBadges
                        .map((badge) {
                          final isTask = badge.type == 'task_created';
                          return ActionChip(
                            visualDensity: VisualDensity.compact,
                            avatar: Icon(
                              isTask
                                  ? Icons.check_circle_outline_rounded
                                  : Icons.sticky_note_2_outlined,
                              size: 16,
                              color: AppColors.success,
                            ),
                            label: Text(
                              badge.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurface,
                              ),
                            ),
                            onPressed: onActionTap != null
                                ? () => onActionTap!(badge.type)
                                : null,
                          );
                        })
                        .toList(growable: false),
                  ),
                ],
                const SizedBox(height: 4),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      message.providerLabel != null && !isUser
                          ? '${message.providerLabel} · ${DateFormatter.formatTime(message.createdAt)}'
                          : DateFormatter.formatTime(message.createdAt),
                      style: theme.textTheme.labelSmall,
                    ),
                    if (!isUser && !message.isError) ...<Widget>[
                      const SizedBox(width: 6),
                      if (onSpeakTap != null) ...<Widget>[
                        InkWell(
                          onTap: onSpeakTap,
                          borderRadius: BorderRadius.circular(6),
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: Icon(
                              isSpeaking
                                  ? Icons.stop_circle_outlined
                                  : Icons.volume_up_outlined,
                              size: 14,
                              color: isSpeaking
                                  ? theme.colorScheme.secondary
                                  : theme.textTheme.labelSmall?.color,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      InkWell(
                        onTap: () async {
                          await Clipboard.setData(
                            ClipboardData(text: message.content),
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Copied Leo\'s reply'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        },
                        borderRadius: BorderRadius.circular(6),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            Icons.copy_rounded,
                            size: 13,
                            color: theme.textTheme.labelSmall?.color,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Parses lightweight `**bold**` spans cleanly without third-party overhead.
class _FormattedMessageText extends StatelessWidget {
  const _FormattedMessageText({required this.text, required this.baseStyle});

  final String text;
  final TextStyle baseStyle;

  @override
  Widget build(BuildContext context) {
    final pattern = RegExp(r'\*\*(.+?)\*\*');
    final spans = <InlineSpan>[];
    var cursor = 0;

    for (final match in pattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(1),
          style: baseStyle.copyWith(fontWeight: FontWeight.w700),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }

    return SelectableText.rich(TextSpan(style: baseStyle, children: spans));
  }
}
