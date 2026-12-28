import 'package:flutter/material.dart';

/// Covers [child] while something runs that must not be interrupted, such as
/// replacing the database.
class AppBusy extends StatelessWidget {
  const AppBusy({super.key, required this.isBusy, required this.child});

  final bool isBusy;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isBusy,
      child: Stack(
        fit: StackFit.expand,
        children: [
          child,
          if (isBusy)
            ColoredBox(
              color: Colors.white.withValues(alpha: 0.7),
              child: const Center(child: CircularProgressIndicator()),
            ),
        ],
      ),
    );
  }
}
