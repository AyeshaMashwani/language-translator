import 'dart:ui';

import 'package:flutter/material.dart';

import '../theme/glass_style.dart';

/// The rounded text area used inside the input / output cards.
class GlassBox extends StatelessWidget {
  const GlassBox({super.key, required this.child, this.height = 200});

  final Widget child;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 15, sigmaY: 15),
        child: Container(
          height: height,
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: GlassStyle.boxGradient(context),
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: GlassStyle.boxBorder(context),
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: GlassStyle.shadow(context, 0.08),
                blurRadius: 16,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}
