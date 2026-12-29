import 'dart:math' as math;

import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// One bar of an [AppBarChart].
class ChartBar {
  const ChartBar({
    required this.value,
    required this.text,
    required this.name,
    required this.axisName,
    this.note,
  });

  final double value;

  /// The value in words, for example `12,000 Ks`.
  final String text;

  /// What the bar stands for, usually a period.
  final String name;

  /// A short [name] for the axis.
  final String axisName;

  /// Shown next to the name of the chosen bar.
  final String? note;
}

/// Bars over time. Tap or drag to read a bar.
class AppBarChart extends StatefulWidget {
  const AppBarChart({
    super.key,
    required this.bars,
    this.series,
    this.actionOf,
  });

  final List<ChartBar> bars;

  /// What the bars measure. The bars grow again when it changes.
  final Object? series;

  /// A button for the chosen bar.
  final Widget? Function(int index)? actionOf;

  @override
  State<AppBarChart> createState() => _AppBarChartState();
}

class _AppBarChartState extends State<AppBarChart> {
  static const _height = 200.0;

  int? _selected;

  static List<String> _names(AppBarChart chart) => [
    for (final bar in chart.bars) bar.name,
  ];

  @override
  void didUpdateWidget(covariant AppBarChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another series keeps the chosen period, other periods do not.
    if (!listEquals(_names(oldWidget), _names(widget))) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final values = [for (final bar in widget.bars) bar.value];
    if (values.every((value) => value == 0)) {
      return SizedBox(
        height: _height,
        child: AppEmptyState(
          icon: LucideIcons.chartNoAxesCombined,
          message: 'no_data'.tr,
        ),
      );
    }

    final scale = _Scale.of(values);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildReadout(values),
        const SizedBox(height: AppSpace.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final plot = _Plot(
              Size(constraints.maxWidth, _height),
              values.length,
              scale,
              AppText.badge
                  .copyWith(color: AppColors.muted, fontWeight: FontWeight.w400)
                  .withAppFont(context),
            );
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapUp: (details) {
                final index = plot.indexAt(details.localPosition.dx);
                setState(() => _selected = _selected == index ? null : index);
              },
              onHorizontalDragUpdate: (details) {
                final index = plot.indexAt(details.localPosition.dx);
                if (index != _selected) setState(() => _selected = index);
              },
              child: TweenAnimationBuilder(
                key: ValueKey((widget.series, widget.bars.first.name)),
                tween: Tween(begin: 0.0, end: 1.0),
                duration: MediaQuery.disableAnimationsOf(context)
                    ? Duration.zero
                    : const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                builder: (context, growth, _) => CustomPaint(
                  size: plot.size,
                  painter: _BarsPainter(
                    plot: plot,
                    values: values,
                    labels: _axisLabels(),
                    selected: _selected,
                    growth: growth,
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  /// The chosen bar, or the highest one.
  Widget _buildReadout(List<double> values) {
    final selected = _selected;
    final bar =
        widget.bars[selected ?? values.indexOf(values.reduce(math.max))];
    final action = selected == null ? null : widget.actionOf?.call(selected);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bar.text, style: AppText.title),
                Text(
                  [
                    if (selected == null) 'highest'.tr,
                    bar.name,
                    if (selected != null) ?bar.note,
                  ].join(' · '),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.detail,
                ),
              ],
            ),
          ),
          if (selected == null) ...[
            const Icon(LucideIcons.pointer, size: 14, color: AppColors.muted),
            const SizedBox(width: 4),
            Text('tap_bar_hint'.tr, style: AppText.detail),
          ],
          ?action,
        ],
      ),
    );
  }

  /// Names of the first, middle and last bar.
  Map<int, String> _axisLabels() {
    final last = widget.bars.length - 1;
    return {
      for (final index in {0, last ~/ 2, last})
        index: widget.bars[index].axisName,
    };
  }
}

/// Round numbers for the vertical axis. Always contains 0.
class _Scale {
  const _Scale(this.bottom, this.top, this.step);

  factory _Scale.of(List<double> values) {
    final low = math.min(0.0, values.reduce(math.min));
    final high = math.max(0.0, values.reduce(math.max));
    // Never below 1, because half an order does not exist.
    final rough = math.max(1.0, (high - low) / 3);
    final unit = math.pow(10, (math.log(rough) / math.ln10).floor()).toDouble();
    final step = [
      1.0,
      2.0,
      5.0,
      10.0,
    ].map((factor) => factor * unit).firstWhere((step) => step >= rough);
    return _Scale(
      (low / step).floor() * step,
      (high / step).ceil() * step,
      step,
    );
  }

  final double bottom;
  final double top;
  final double step;

  List<double> get ticks => [
    for (var i = 0; i <= ((top - bottom) / step).round(); i++)
      bottom + i * step,
  ];

  String label(double value) => math.max(top, -bottom) >= 10000
      ? NumberFormat.compact(locale: 'en_US').format(value)
      : formatNumber(value);
}

/// Where things are in the chart, shared by painting and tapping.
class _Plot {
  _Plot(this.size, this.count, this.scale, this.labelStyle);

  static const top = 8.0;
  static const labelHeight = 24.0;

  final Size size;
  final int count;
  final _Scale scale;
  final TextStyle labelStyle;

  /// Leaves room for the widest number of the vertical axis.
  late final double left =
      scale.ticks
          .map((tick) => text(scale.label(tick)).width)
          .reduce(math.max) +
      AppSpace.sm;

  double get bottom => size.height - labelHeight;
  double get slot => (size.width - left) / count;

  double center(int index) => left + slot * (index + 0.5);

  double y(double value) =>
      bottom -
      (bottom - top) * (value - scale.bottom) / (scale.top - scale.bottom);

  int indexAt(double dx) => ((dx - left) / slot).floor().clamp(0, count - 1);

  TextPainter text(String value) => TextPainter(
    text: TextSpan(text: value, style: labelStyle),
    textDirection: TextDirection.ltr,
  )..layout();
}

class _BarsPainter extends CustomPainter {
  const _BarsPainter({
    required this.plot,
    required this.values,
    required this.labels,
    required this.selected,
    required this.growth,
  });

  final _Plot plot;
  final List<double> values;
  final Map<int, String> labels;
  final int? selected;

  /// 0 to 1 while the bars grow.
  final double growth;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.border
      ..strokeWidth = 1;
    for (final tick in plot.scale.ticks) {
      final y = plot.y(tick);
      canvas.drawLine(Offset(plot.left, y), Offset(size.width, y), line);
      final text = plot.text(plot.scale.label(tick));
      text.paint(
        canvas,
        Offset(plot.left - AppSpace.sm - text.width, y - text.height / 2),
      );
    }

    // Also shows which day is chosen when it has no bar.
    if (selected case final index?) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(
            plot.center(index) - math.max(plot.slot, 8) / 2,
            _Plot.top,
            plot.center(index) + math.max(plot.slot, 8) / 2,
            plot.bottom,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = AppColors.primary.withValues(alpha: 0.10),
      );
    }

    final width = (plot.slot - 2).clamp(1.0, 24.0);
    final radius = Radius.circular(math.min(4, width / 2));
    final zero = plot.y(0);
    for (final (index, value) in values.indexed) {
      if (value == 0) continue;
      final end = plot.y(value * growth);
      final isFaded = selected != null && selected != index;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTRB(
            plot.center(index) - width / 2,
            math.min(zero, end),
            plot.center(index) + width / 2,
            math.max(zero, end),
          ),
          topLeft: value > 0 ? radius : Radius.zero,
          topRight: value > 0 ? radius : Radius.zero,
          bottomLeft: value < 0 ? radius : Radius.zero,
          bottomRight: value < 0 ? radius : Radius.zero,
        ),
        Paint()
          ..color = isFaded
              ? AppColors.primary.withValues(alpha: 0.35)
              : AppColors.primary,
      );
    }

    for (final MapEntry(key: index, value: label) in labels.entries) {
      final text = plot.text(label);
      final x = plot.center(index) - text.width / 2;
      text.paint(
        canvas,
        Offset(
          x.clamp(plot.left, size.width - text.width),
          plot.bottom + AppSpace.sm,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) =>
      oldDelegate.growth != growth ||
      oldDelegate.selected != selected ||
      oldDelegate.plot.size != plot.size ||
      oldDelegate.plot.labelStyle != plot.labelStyle ||
      !listEquals(oldDelegate.values, values) ||
      !mapEquals(oldDelegate.labels, labels);
}
