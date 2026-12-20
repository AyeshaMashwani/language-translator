import 'package:flutter/material.dart';

import '../theme/glass_style.dart';

/// Gradient page background (light / dark).
class AppBackground extends StatelessWidget {
  const AppBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: GlassStyle.pageGradient(context),
          stops: const [0.0, 0.5, 1.0],
        ),
      ),
      child: child,
    );
  }
}
