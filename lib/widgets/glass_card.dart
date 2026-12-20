import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/glass_style.dart';

class GlassCard extends StatelessWidget {
  const GlassCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bool dark = GlassStyle.isDark(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 25, sigmaY: 25),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: GlassStyle.cardGradient(context),
            ),
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: GlassStyle.cardBorder(context),
              width: 2.5,
            ),
            boxShadow: [
              BoxShadow(
                color: GlassStyle.shadow(context, 0.12),
                blurRadius: 28,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: Colors.white.withValues(alpha: dark ? 0.03 : 0.5),
                blurRadius: 16,
                offset: const Offset(-4, -4),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
