import 'package:flutter/material.dart';

import '../theme/glass_style.dart';

enum SoftTone { light, medium, danger }

/// Small round icon button used in the card toolbars.
class SoftIconButton extends StatelessWidget {
  const SoftIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.tone = SoftTone.light,
  });

  final Widget icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final SoftTone tone;

  /// (background, foreground) colors for a tone.
  static (Color, Color) colorsFor(BuildContext context, SoftTone tone) {
    final bool dark = GlassStyle.isDark(context);
    return switch (tone) {
      SoftTone.light =>
        dark
            ? (const Color(0xFF2F4A35), const Color(0xFFB7DDB0))
            : (const Color(0xFFE8F5E3), const Color(0xFF5A7C4A)),
      SoftTone.medium =>
        dark
            ? (const Color(0xFF3A5A3F), const Color(0xFFC4E6BD))
            : (const Color(0xFFD4E8D0), const Color(0xFF4A6B3F)),
      SoftTone.danger =>
        dark
            ? (const Color(0xFF4A2B27), const Color(0xFFF0A59A))
            : (const Color(0xFFFFE8E0), const Color(0xFFB85C50)),
    };
  }

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = colorsFor(context, tone);
    return IconButton.filled(
      onPressed: onPressed,
      icon: icon,
      tooltip: tooltip,
      style: IconButton.styleFrom(backgroundColor: bg, foregroundColor: fg),
    );
  }
}
