import 'package:leo_ai_assistant/core/theme/app_colors.dart';
import 'package:material_ui/material_ui.dart';

/// Signature Leo brand emblem avatar with subtle indigo-to-cyan gradient.
class LeoAvatar extends StatelessWidget {
  const LeoAvatar({this.size = 36, this.showGlow = false, super.key});

  final double size;
  final bool showGlow;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: AppColors.leoBrandGradient,
        boxShadow: showGlow
            ? <BoxShadow>[
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.35),
                  blurRadius: size * 0.35,
                  spreadRadius: size * 0.04,
                ),
              ]
            : null,
      ),
      child: Center(
        child: Icon(
          Icons.auto_awesome_rounded,
          color: Colors.white,
          size: size * 0.52,
        ),
      ),
    );
  }
}
