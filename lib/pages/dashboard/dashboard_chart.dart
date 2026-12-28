import 'dart:math' as math;

import 'package:abpos/controllers/dashboard_controller.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart' show DateFormat, NumberFormat;
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Bars of one [metric] over time. Tap or drag to read a bar.
class DashboardChart extends StatefulWidget {
  const DashboardChart({
    super.key,
    required this.buckets,
    required this.metric,
    required this.onOpenOrders,
  });

  final List<DashboardBucket> buckets;
  final DashboardMetric metric;

  /// Shows the orders behind a bar.
  final ValueChanged<DashboardBucket> onOpenOrders;

  @override
  State<DashboardChart> createState() => _DashboardChartState();
}

class _DashboardChartState extends State<DashboardChart> {
  static const _height = 200.0;

  int? _selected;

  @override
  void didUpdateWidget(covariant DashboardChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another metric keeps the chosen day, another period does not.
    if (!listEquals(oldWidget.buckets, widget.buckets)) _selected = null;
  }

  @override
  Widget build(BuildContext context) {
    final buckets = widget.buckets;
    final values = [
      for (final bucket in buckets) widget.metric.of(bucket.totals),
    ];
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
              buckets.length,
              scale,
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
                key: ValueKey((widget.metric, buckets.first)),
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
    final index = selected ?? values.indexOf(values.reduce(math.max));
    final bucket = widget.buckets[index];
    final orders = bucket.totals.orders.round();
    final isOrders = widget.metric == DashboardMetric.orders;

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isOrders
                      ? formatCount('order', orders)
                      : formatMoney(values[index]),
                  style: AppText.title,
                ),
                Text(
                  [
                    if (selected == null) 'highest'.tr,
                    _describe(bucket),
                    if (selected != null && !isOrders)
                      formatCount('order', orders),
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
          ] else if (orders > 0)
            TextButton(
              onPressed: () => widget.onOpenOrders(bucket),
              child: Text('view_orders'.tr),
            ),
        ],
      ),
    );
  }

  static String _describe(DashboardBucket bucket) {
    final start = bucket.start;
    return switch (bucket.size) {
      DashboardBucketSize.hour =>
        '${DateFormat('h a').format(start)} - '
            '${DateFormat('h a').format(start.add(const Duration(hours: 1)))}',
      DashboardBucketSize.day => formatDate(start),
      DashboardBucketSize.week =>
        '${DateFormat('d MMM').format(start)} - '
            '${DateFormat('d MMM yyyy').format(bucket.end)}',
      DashboardBucketSize.month => DateFormat('MMM yyyy').format(start),
    };
  }

  /// Names of the first, middle and last bar.
  Map<int, String> _axisLabels() {
    final last = widget.buckets.length - 1;
    return {
      for (final index in {0, last ~/ 2, last})
        index: DateFormat(switch (widget.buckets[index].size) {
          DashboardBucketSize.hour => 'h a',
          DashboardBucketSize.month => 'MMM yyyy',
          _ => 'd MMM',
        }).format(widget.buckets[index].start),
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
  _Plot(this.size, this.count, this.scale)
    : left =
          scale.ticks
              .map((tick) => text(scale.label(tick)).width)
              .reduce(math.max) +
          AppSpace.sm;

  static const top = 8.0;
  static const labelHeight = 24.0;

  final Size size;
  final int count;
  final _Scale scale;
  final double left;

  double get bottom => size.height - labelHeight;
  double get slot => (size.width - left) / count;

  double center(int index) => left + slot * (index + 0.5);

  double y(double value) =>
      bottom -
      (bottom - top) * (value - scale.bottom) / (scale.top - scale.bottom);

  int indexAt(double dx) => ((dx - left) / slot).floor().clamp(0, count - 1);

  static TextPainter text(String value) => TextPainter(
    text: TextSpan(
      text: value,
      style: AppText.badge.copyWith(
        color: AppColors.muted,
        fontWeight: FontWeight.w400,
      ),
    ),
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
      final text = _Plot.text(plot.scale.label(tick));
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
      final text = _Plot.text(label);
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
      !listEquals(oldDelegate.values, values);
}
