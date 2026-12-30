import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:leo_ai_assistant/l10n/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

/// Bottom message composer with voice dictation, send button, multiline
/// expansion, and safe area padding.
class ChatInputBar extends StatefulWidget {
  const ChatInputBar({
    required this.isGenerating,
    required this.onSend,
    this.isListening = false,
    this.onToggleVoice,
    super.key,
  });

  final bool isGenerating;
  final Future<void> Function(String text) onSend;
  final bool isListening;
  final Future<void> Function(ValueChanged<String> onTranscript)? onToggleVoice;

  @override
  State<ChatInputBar> createState() => _ChatInputBarState();
}

class _ChatInputBarState extends State<ChatInputBar> {
  final TextEditingController _controller = TextEditingController();
  bool _hasText = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(_onTextChanged);
  }

  void _onTextChanged() {
    final hasText = _controller.text.trim().isNotEmpty;
    if (hasText != _hasText) {
      setState(() => _hasText = hasText);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_onTextChanged);
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty || widget.isGenerating) return;
    _controller.clear();
    await widget.onSend(text);
  }

  void _applyTranscript(String transcript) {
    if (!mounted) return;
    _controller.value = TextEditingValue(
      text: transcript,
      selection: TextSelection.collapsed(offset: transcript.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final canSend = _hasText && !widget.isGenerating;

    return Container(
      padding: const EdgeInsets.fromLTRB(
        AppConstants.spaceMd,
        10,
        AppConstants.spaceMd,
        12,
      ),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(top: BorderSide(color: theme.colorScheme.outline)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: <Widget>[
          if (widget.onToggleVoice != null) ...<Widget>[
            SizedBox(
              width: 44,
              height: 48,
              child: IconButton(
                tooltip: widget.isListening ? 'Stop listening' : 'Voice input',
                onPressed: widget.isGenerating
                    ? null
                    : () => widget.onToggleVoice!(_applyTranscript),
                style: widget.isListening
                    ? IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.error.withValues(
                          alpha: 0.16,
                        ),
                        foregroundColor: theme.colorScheme.error,
                      )
                    : null,
                icon: Icon(
                  widget.isListening
                      ? Icons.stop_circle_rounded
                      : Icons.mic_rounded,
                ),
              ),
            ),
            const SizedBox(width: 4),
          ],
          Expanded(
            child: TextField(
              controller: _controller,
              minLines: 1,
              maxLines: 5,
              maxLength: AppConstants.maxMessageLength,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: widget.isListening
                    ? 'Listening...'
                    : l10n.chatAskHint,
                counterText: '',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppConstants.radiusLg),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 1.5,
                  ),
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 48,
            height: 48,
            child: IconButton.filled(
              onPressed: canSend ? _submit : null,
              tooltip: l10n.chatSendTooltip,
              style: IconButton.styleFrom(shape: const CircleBorder()),
              icon: widget.isGenerating
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.arrow_upward_rounded),
            ),
          ),
        ],
      ),
    );
  }
}
