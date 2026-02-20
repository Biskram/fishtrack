import 'package:flutter/material.dart';

import '../utils/constants.dart';

class SimpleLineChart extends StatelessWidget {
  final List<int> values;
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onSelect;
  final double height;
  final String? Function(int index)? tooltipBuilder;
  final Color? lineColor;
  final Color? fillColor;
  final Color? tooltipBackground;
  final Color? tooltipTextColor;
  final Color? tooltipBorderColor;
  final Color? markerColor;
  final Color? markerBorderColor;
  final double markerRadius;
  final double markerBorderWidth;
  final double? maxValueOverride;
  final bool showLabels;
  final VoidCallback? onRelease;

  const SimpleLineChart({
    super.key,
    required this.values,
    required this.labels,
    this.selectedIndex = 0,
    this.onSelect,
    this.height = 180,
    this.tooltipBuilder,
    this.lineColor,
    this.fillColor,
    this.tooltipBackground,
    this.tooltipTextColor,
    this.tooltipBorderColor,
    this.markerColor,
    this.markerBorderColor,
    this.markerRadius = 5,
    this.markerBorderWidth = 0,
    this.maxValueOverride,
    this.showLabels = true,
    this.onRelease,
  });

  @override
  Widget build(BuildContext context) {
    final maxVal = (maxValueOverride ??
            (values.isEmpty
                ? 1
                : values.reduce((a, b) => a > b ? a : b)))
        .clamp(1, 100);
    return GestureDetector(
      onPanDown: (d) => _updateSelection(context, d.localPosition.dx),
      onHorizontalDragUpdate: (d) =>
          _updateSelection(context, d.localPosition.dx),
      onPanEnd: (_) => onRelease?.call(),
      onPanCancel: () => onRelease?.call(),
      onTapUp: (_) => onRelease?.call(),
      child: CustomPaint(
        painter: _ChartPainter(
          values: values,
          labels: labels,
          maxValue: maxVal.toDouble(),
          selectedIndex: selectedIndex,
          tooltipBuilder: tooltipBuilder,
          lineColor: lineColor,
          fillColor: fillColor,
          tooltipBackground: tooltipBackground,
          tooltipTextColor: tooltipTextColor,
          tooltipBorderColor: tooltipBorderColor,
          markerColor: markerColor,
          markerBorderColor: markerBorderColor,
          markerRadius: markerRadius,
          markerBorderWidth: markerBorderWidth,
          showLabels: showLabels,
        ),
        size: Size(double.infinity, height),
      ),
    );
  }

  void _updateSelection(BuildContext context, double dx) {
    if (onSelect == null || values.length < 2) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return;
    final width = box.size.width;
    final step = width / (values.length - 1);
    final idx = (dx / step).clamp(0, values.length - 1).round();
    onSelect!(idx);
  }
}

class _ChartPainter extends CustomPainter {
  final List<int> values;
  final List<String> labels;
  final double maxValue;
  final int selectedIndex;
  final String? Function(int index)? tooltipBuilder;
  final Color? lineColor;
  final Color? fillColor;
  final Color? tooltipBackground;
  final Color? tooltipTextColor;
  final Color? tooltipBorderColor;
  final Color? markerColor;
  final Color? markerBorderColor;
  final double markerRadius;
  final double markerBorderWidth;
  final bool showLabels;
  static const double _labelPadding = 18;

  _ChartPainter({
    required this.values,
    required this.labels,
    required this.maxValue,
    required this.selectedIndex,
    required this.tooltipBuilder,
    required this.lineColor,
    required this.fillColor,
    required this.tooltipBackground,
    required this.tooltipTextColor,
    required this.tooltipBorderColor,
    required this.markerColor,
    required this.markerBorderColor,
    required this.markerRadius,
    required this.markerBorderWidth,
    required this.showLabels,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (values.length < 2) return;
    final safeIndex = selectedIndex.clamp(0, values.length - 1);
    final plotHeight = (size.height - _labelPadding).clamp(0.0, size.height);
    final resolvedLineColor = lineColor ?? AppColors.primary;
    final resolvedFillColor = fillColor ?? AppColors.primary;
    final paintLine = Paint()
      ..color = resolvedLineColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;

    final paintFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          resolvedFillColor.withValues(alpha: 0.35),
          Colors.transparent,
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, plotHeight));

    final path = Path();
    final fillPath = Path();
    for (var i = 0; i < values.length; i++) {
      final x = i * size.width / (values.length - 1);
      final y = plotHeight - (values[i] / maxValue) * plotHeight;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, plotHeight);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
      if (i == values.length - 1) {
        fillPath.lineTo(x, plotHeight);
        fillPath.close();
      }
    }
    canvas.drawPath(fillPath, paintFill);
    canvas.drawPath(path, paintLine);

    // Selected marker
    final selX = safeIndex * size.width / (values.length - 1);
    final selY = plotHeight - (values[safeIndex] / maxValue) * plotHeight;
    final markerPaint = Paint()
      ..color = markerColor ?? Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(selX, selY), markerRadius, markerPaint);
    if (markerBorderWidth > 0) {
      final borderPaint = Paint()
        ..color = markerBorderColor ?? Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = markerBorderWidth;
      canvas.drawCircle(Offset(selX, selY), markerRadius, borderPaint);
    }
    final tooltip = tooltipBuilder?.call(safeIndex);
    if (tooltip != null && tooltip.isNotEmpty) {
      final tp = TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: tooltip,
          style: TextStyle(
            color: tooltipTextColor ?? Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 11,
          ),
        ),
      )..layout();
      const padX = 8.0;
      const padY = 6.0;
      final bubbleW = tp.width + padX * 2;
      final bubbleH = tp.height + padY * 2;
      final bubbleX =
          (selX - bubbleW / 2).clamp(4.0, size.width - bubbleW - 4.0);
      final bubbleY = (selY - bubbleH - 14).clamp(2.0, plotHeight - bubbleH);
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(bubbleX, bubbleY, bubbleW, bubbleH),
        const Radius.circular(10),
      );
      final bubblePaint = Paint()
        ..color = (tooltipBackground ?? AppColors.surface3)
            .withValues(alpha: 0.92);
      canvas.drawRRect(rrect, bubblePaint);
      if (tooltipBorderColor != null) {
        final borderPaint = Paint()
          ..color = tooltipBorderColor!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1;
        canvas.drawRRect(rrect, borderPaint);
      }
      tp.paint(canvas, Offset(bubbleX + padX, bubbleY + padY));
    }

    if (showLabels) {
      // Labels bottom (every 3rd to avoid clutter)
      final textPainter = TextPainter(textDirection: TextDirection.ltr);
      for (var i = 0; i < labels.length; i++) {
        if (i % 3 != 0) continue;
        final label = labels[i];
        textPainter.text = TextSpan(
          text: label,
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 10,
            fontWeight: FontWeight.w800,
          ),
        );
        textPainter.layout();
        final lx = i * size.width / (labels.length - 1) - textPainter.width / 2;
        final ly = plotHeight + 2;
        textPainter.paint(
          canvas,
          Offset(lx.clamp(0, size.width - textPainter.width), ly),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter oldDelegate) =>
      oldDelegate.values != values ||
      oldDelegate.selectedIndex != selectedIndex ||
      oldDelegate.showLabels != showLabels;
}
