import 'package:abpos/data/repositories/dashboard_repository.dart';
import 'package:abpos/theme/app_theme.dart';
import 'package:abpos/utils/formatters.dart';
import 'package:abpos/widgets/app_status.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

class OrderTrendChart extends StatefulWidget {
  const OrderTrendChart({super.key, required this.points});

  final List<DashboardTrendPoint> points;

  @override
  State<OrderTrendChart> createState() => _OrderTrendChartState();
}

class _OrderTrendChartState extends State<OrderTrendChart> {
  int? _selectedIndex;

  @override
  void didUpdateWidget(covariant OrderTrendChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.points != widget.points) {
      _selectedIndex = null;
    }
  }

  void _handleGesture(Offset localPosition, Size size) {
    if (widget.points.isEmpty) return;

    const horizontalPadding = 8.0;
    final chartWidth = size.width - horizontalPadding * 2;
    if (chartWidth <= 0) return;

    final dx = localPosition.dx - horizontalPadding;
    final pct = dx / chartWidth;
    final index = (pct * (widget.points.length - 1)).round().clamp(
      0,
      widget.points.length - 1,
    );

    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final points = widget.points;
    if (points.isEmpty) {
      return AppEmptyState(
        icon: LucideIcons.chartNoAxesCombined,
        message: 'no_order_trend'.tr,
      );
    }

    final index = _selectedIndex;
    final selected = index != null && index < points.length
        ? points[index]
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The day under the finger, or the whole period.
        Text(
          selected == null
              ? _describe(
                  points.fold(0, (sum, point) => sum + point.orderCount),
                  points.fold(0, (sum, point) => sum + point.totalSales),
                )
              : '${formatDate(selected.date)} · '
                    '${_describe(selected.orderCount, selected.totalSales)}',
          style: AppText.detail,
        ),
        const SizedBox(height: AppSpace.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, 210);
            return GestureDetector(
              onTapDown: (details) =>
                  _handleGesture(details.localPosition, size),
              onHorizontalDragUpdate: (details) =>
                  _handleGesture(details.localPosition, size),
              child: CustomPaint(
                size: size,
                painter: _InteractiveTrendLinePainter(
                  points: points,
                  color: AppColors.primary,
                  selectedIndex: _selectedIndex,
                ),
              ),
            );
          },
        ),
        const SizedBox(height: AppSpace.sm),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(formatDate(points.first.date), style: AppText.detail),
            if (points.length > 1)
              Text(formatDate(points.last.date), style: AppText.detail),
          ],
        ),
      ],
    );
  }

  static String _describe(int orders, double sales) =>
      '${formatCount('order', orders)} · ${formatMoney(sales)}';
}

class _InteractiveTrendLinePainter extends CustomPainter {
  const _InteractiveTrendLinePainter({
    required this.points,
    required this.color,
    this.selectedIndex,
  });

  final List<DashboardTrendPoint> points;
  final Color color;
  final int? selectedIndex;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;

    if (points.length == 1) {
      canvas.drawCircle(
        Offset(size.width / 2, size.height / 2),
        4,
        Paint()..color = color,
      );
      return;
    }

    const horizontalPadding = 8.0;
    const verticalPadding = 16.0;
    final chartWidth = size.width - horizontalPadding * 2;
    final chartHeight = size.height - verticalPadding * 2;
    final maxValue = points
        .map((point) => point.totalSales)
        .reduce((a, b) => a > b ? a : b);
    final safeMax = maxValue <= 0 ? 1.0 : maxValue;

    final gridPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.06)
      ..strokeWidth = 1;
    for (var i = 0; i < 4; i++) {
      final y = verticalPadding + chartHeight / 3 * i;
      canvas.drawLine(
        Offset(horizontalPadding, y),
        Offset(size.width - horizontalPadding, y),
        gridPaint,
      );
    }

    final offsets = <Offset>[];
    for (var i = 0; i < points.length; i++) {
      final dx = horizontalPadding + chartWidth * (i / (points.length - 1));
      final dy =
          verticalPadding +
          chartHeight -
          chartHeight * (points[i].totalSales / safeMax);
      offsets.add(Offset(dx, dy));
    }

    final path = Path()..moveTo(offsets.first.dx, offsets.first.dy);
    for (var i = 1; i < offsets.length; i++) {
      final previous = offsets[i - 1];
      final current = offsets[i];
      final controlX = (previous.dx + current.dx) / 2;
      path.cubicTo(
        controlX,
        previous.dy,
        controlX,
        current.dy,
        current.dx,
        current.dy,
      );
    }

    final fillPath = Path.from(path)
      ..lineTo(offsets.last.dx, size.height - verticalPadding)
      ..lineTo(offsets.first.dx, size.height - verticalPadding)
      ..close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            color.withValues(alpha: 0.26),
            color.withValues(alpha: 0.02),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke,
    );

    if (selectedIndex != null && selectedIndex! < offsets.length) {
      final selectedOffset = offsets[selectedIndex!];
      final guidePaint = Paint()
        ..color = color.withValues(alpha: 0.25)
        ..strokeWidth = 1.5;

      const dashHeight = 5;
      const dashGap = 3;
      double startY = verticalPadding;
      while (startY < size.height - verticalPadding) {
        canvas.drawLine(
          Offset(selectedOffset.dx, startY),
          Offset(selectedOffset.dx, startY + dashHeight),
          guidePaint,
        );
        startY += dashHeight + dashGap;
      }
    }

    for (var i = 0; i < offsets.length; i++) {
      final offset = offsets[i];
      final isSelected = selectedIndex == i;

      if (isSelected) {
        canvas.drawCircle(
          offset,
          8,
          Paint()..color = color.withValues(alpha: 0.22),
        );
        canvas.drawCircle(offset, 5, Paint()..color = color);
        canvas.drawCircle(offset, 2.5, Paint()..color = Colors.white);
      } else {
        canvas.drawCircle(offset, 4.5, Paint()..color = color);
        canvas.drawCircle(offset, 2.5, Paint()..color = Colors.white);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _InteractiveTrendLinePainter oldDelegate) {
    return oldDelegate.points != points ||
        oldDelegate.color != color ||
        oldDelegate.selectedIndex != selectedIndex;
  }
}
