import 'package:material_ui/material_ui.dart';

/// Brand and semantic color tokens for Leo.
abstract final class AppColors {
  // Brand accents
  static const Color primary = Color(0xFF4F46E5); // Indigo 600
  static const Color primaryBright = Color(0xFF818CF8); // Indigo 400
  static const Color accent = Color(0xFF06B6D4); // Cyan 500
  static const Color accentSoft = Color(0xFF22D3EE); // Cyan 400

  // Semantic statuses
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color danger = Color(0xFFEF4444);

  // Dark surfaces (deep obsidian-slate palette)
  static const Color darkBackground = Color(0xFF0B1020);
  static const Color darkSurface = Color(0xFF121A30);
  static const Color darkSurfaceElevated = Color(0xFF192440);
  static const Color darkBorder = Color(0xFF263354);
  static const Color darkTextPrimary = Color(0xFFF1F5F9);
  static const Color darkTextSecondary = Color(0xFF94A3B8);

  // Light surfaces (crisp cool porcelain palette)
  static const Color lightBackground = Color(0xFFF6F8FC);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceElevated = Color(0xFFEEF2FA);
  static const Color lightBorder = Color(0xFFDCE3F0);
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF475569);

  static const LinearGradient leoBrandGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: <Color>[primary, accent],
  );
}
