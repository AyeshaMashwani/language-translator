import 'package:flutter/material.dart';

/// Colors for the glass look, in light and dark mode.
class GlassStyle {
  static const Color accent = Color(0xFF7FB069);

  static bool isDark(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark;

  static Color muted(BuildContext context) =>
      isDark(context) ? Colors.grey.shade400 : Colors.grey.shade700;

  static Color faint(BuildContext context) =>
      isDark(context) ? Colors.grey.shade600 : Colors.grey.shade500;

  static List<Color> pageGradient(BuildContext context) => isDark(context)
      ? const [Color(0xFF16231A), Color(0xFF1F3326), Color(0xFF16282A)]
      : const [Color(0xFF9DC88D), Color(0xFF7FB069), Color(0xFFA8D5BA)];

  static List<Color> cardGradient(BuildContext context) => isDark(context)
      ? [
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0.05),
        ]
      : [
          Colors.white.withValues(alpha: 0.30),
          Colors.white.withValues(alpha: 0.20),
        ];

  static Color cardBorder(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.18 : 0.7);

  static List<Color> boxGradient(BuildContext context) => isDark(context)
      ? [
          Colors.white.withValues(alpha: 0.08),
          Colors.white.withValues(alpha: 0.04),
        ]
      : [
          Colors.white.withValues(alpha: 0.35),
          Colors.white.withValues(alpha: 0.25),
        ];

  static Color boxBorder(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.22 : 0.8);

  static List<Color> tileGradient(BuildContext context) => isDark(context)
      ? [
          Colors.white.withValues(alpha: 0.10),
          Colors.white.withValues(alpha: 0.06),
        ]
      : [
          Colors.white.withValues(alpha: 0.7),
          Colors.white.withValues(alpha: 0.5),
        ];

  static Color tileBorder(BuildContext context) =>
      Colors.white.withValues(alpha: isDark(context) ? 0.12 : 0.3);

  static Color shadow(BuildContext context, double lightAlpha) =>
      Colors.black.withValues(alpha: isDark(context) ? lightAlpha * 3 : lightAlpha);
}
