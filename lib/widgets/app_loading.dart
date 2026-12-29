import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/widgets/app_card.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';

/// Shows [skeleton] until there is a [child], and then fades over to it.
///
/// The child is passed as null, not built later, so that an `Obx` around this
/// sees what the child reads.
class AppLoading extends StatelessWidget {
  const AppLoading({super.key, required this.skeleton, required this.child});

  /// Grey shapes about as big as the content, so that nothing jumps.
  final Widget skeleton;

  /// Null while the data loads.
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      layoutBuilder: (current, previous) =>
          Stack(fit: StackFit.passthrough, children: [...previous, ?current]),
      child: KeyedSubtree(
        key: ValueKey(child == null),
        child: child ?? _Pulse(child: skeleton),
      ),
    );
  }
}

/// Fades [child] a little out and in again.
class _Pulse extends StatefulWidget {
  const _Pulse({required this.child});

  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 800),
  );
  late final _opacity = _controller.drive(
    Tween(begin: 1.0, end: 0.5).chain(CurveTween(curve: Curves.easeInOut)),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.reset();
    } else {
      _controller.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: IgnorePointer(
        child: FadeTransition(opacity: _opacity, child: widget.child),
      ),
    );
  }
}

/// A grey box, for example in the place of a chart or a field.
class SkeletonBox extends StatelessWidget {
  const SkeletonBox({
    super.key,
    this.width,
    required this.height,
    this.radius = AppRadius.card,
  });

  final double? width;
  final double height;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.border,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }
}

/// A grey bar that takes as much height as one line of text in [style].
class SkeletonLine extends StatelessWidget {
  const SkeletonLine(this.style, {super.key, required this.width});

  final TextStyle style;
  final double width;

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.textScalerOf(context).scale(style.fontSize!);

    return SizedBox(
      height: size * style.height!,
      child: Align(
        alignment: Alignment.centerLeft,
        child: SkeletonBox(width: width, height: size * 0.75, radius: 4),
      ),
    );
  }
}

/// In the place of an `AppListTile`.
class SkeletonTile extends StatelessWidget {
  const SkeletonTile({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.symmetric(horizontal: AppSpace.lg, vertical: 12.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.sm,
        children: [
          SkeletonLine(AppText.strong, width: 160),
          SkeletonLine(AppText.detail, width: 100),
        ],
      ),
    );
  }
}

/// In the place of an `AppRecordCard`.
class SkeletonRecord extends StatelessWidget {
  const SkeletonRecord({super.key});

  @override
  Widget build(BuildContext context) {
    return const AppCard(
      padding: EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SkeletonLine(AppText.strong, width: 180),
          SizedBox(height: AppSpace.md),
          SkeletonLine(AppText.detail, width: 140),
          Padding(
            padding: EdgeInsets.symmetric(vertical: AppSpace.lg),
            child: Divider(),
          ),
          SkeletonRow(),
        ],
      ),
    );
  }
}

/// Two lines with an amount at the end.
class SkeletonRow extends StatelessWidget {
  const SkeletonRow({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 4,
            children: [
              SkeletonLine(AppText.strong, width: 120),
              SkeletonLine(AppText.detail, width: 80),
            ],
          ),
        ),
        SkeletonLine(AppText.strong, width: 72),
      ],
    );
  }
}

/// The rows of a section, such as the items of a purchase.
class SkeletonRows extends StatelessWidget {
  const SkeletonRows({super.key, required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Column(
      spacing: AppSpace.lg,
      children: [for (var i = 0; i < count; i++) const SkeletonRow()],
    );
  }
}

/// In the place of an `AppStatGrid`.
class SkeletonStats extends StatelessWidget {
  const SkeletonStats({super.key, required this.count, this.hasNote = false});

  final int count;

  /// Whether a small line follows the number.
  final bool hasNote;

  @override
  Widget build(BuildContext context) {
    final card = AppCard(
      padding: const EdgeInsets.all(AppSpace.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpace.sm,
        children: [
          const SkeletonLine(AppText.detail, width: 64),
          const SkeletonLine(AppText.title, width: 96),
          if (hasNote) const SkeletonLine(AppText.badge, width: 80),
        ],
      ),
    );
    return AppCardGrid(cards: [for (var i = 0; i < count; i++) card]);
  }
}

/// The sections of a form with their fields.
class SkeletonForm extends StatelessWidget {
  const SkeletonForm({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.all(AppSpace.lg),
      itemCount: 3,
      separatorBuilder: (_, _) => const SizedBox(height: AppSpace.md),
      itemBuilder: (_, _) => const AppCard(
        padding: EdgeInsets.all(AppSpace.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpace.lg,
          children: [
            SkeletonLine(AppText.strong, width: 140),
            SkeletonBox(height: 48),
            SkeletonBox(height: 48),
            SkeletonBox(height: 48),
          ],
        ),
      ),
    );
  }
}
