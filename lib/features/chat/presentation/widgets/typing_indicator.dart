import 'package:leo_ai_assistant/core/constants/app_constants.dart';
import 'package:material_ui/material_ui.dart';

/// Subtle 3-dot animated typing indicator shown while Leo is generating a reply.
class TypingIndicator extends StatefulWidget {
  const TypingIndicator({super.key});

  @override
  State<TypingIndicator> createState() => _TypingIndicatorState();
}

class _TypingIndicatorState extends State<TypingIndicator>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(AppConstants.radiusMd),
          topRight: Radius.circular(AppConstants.radiusMd),
          bottomRight: Radius.circular(AppConstants.radiusMd),
          bottomLeft: Radius.circular(4),
        ),
        border: Border.all(color: theme.colorScheme.outline),
      ),
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          return Row(
            mainAxisSize: MainAxisSize.min,
            children: List<Widget>.generate(3, (index) {
              final phase = (_controller.value + (index * 0.2)) % 1.0;
              final bounce = phase < 0.5 ? phase * 2 : (1.0 - phase) * 2;
              return Padding(
                padding: EdgeInsets.only(right: index < 2 ? 6 : 0),
                child: Transform.translate(
                  offset: Offset(0, -3.0 * bounce),
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: theme.colorScheme.primary.withValues(
                        alpha: 0.35 + (0.65 * bounce),
                      ),
                    ),
                  ),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
