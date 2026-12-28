import 'package:abpos/theme/app_theme.dart';
import 'package:flutter/material.dart';

/// A round sample of a colour.
class ColorDot extends StatelessWidget {
  const ColorDot(this.color, {super.key, this.size = 14, this.child});

  /// Null shows an empty circle.
  final Color? color;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: child,
    );
  }
}
