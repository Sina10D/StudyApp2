// نمودار خطی ساده‌ی پیشرفت (بدون هیچ پکیج اضافه، فقط با CustomPaint).
// محور عمودی: نمره‌ی درصدی ۰ تا ۱۰۰. محور افقی: به ترتیب آزمون‌هایی که دادی.

import 'package:flutter/material.dart';

class ProgressChart extends StatelessWidget {
  /// درصدها به ترتیب زمان (هر عدد بین ۰ و ۱۰۰)
  final List<double> values;

  const ProgressChart({super.key, required this.values});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return SizedBox(
      height: 180,
      width: double.infinity,
      child: CustomPaint(
        painter: _ChartPainter(
          values: values,
          lineColor: cs.primary,
          gridColor: cs.outlineVariant,
          textColor: cs.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  final List<double> values;
  final Color lineColor;
  final Color gridColor;
  final Color textColor;

  _ChartPainter({
    required this.values,
    required this.lineColor,
    required this.gridColor,
    required this.textColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const left = 34.0; // جا برای عددهای محور عمودی
    const right = 8.0;
    const top = 8.0;
    const bottom = 8.0;
    final w = size.width - left - right;
    final h = size.height - top - bottom;

    // خط‌های راهنما و عددهای ۰ و ۵۰ و ۱۰۰
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (final v in [0, 50, 100]) {
      final y = top + h * (1 - v / 100);
      canvas.drawLine(Offset(left, y), Offset(size.width - right, y), gridPaint);
      final tp = TextPainter(
        text: TextSpan(
          text: '$v',
          style: TextStyle(color: textColor, fontSize: 11),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    if (values.isEmpty) return;

    // نقطه‌ها
    final points = <Offset>[];
    for (var i = 0; i < values.length; i++) {
      final x = values.length == 1 ? left + w / 2 : left + w * i / (values.length - 1);
      final v = values[i].clamp(0.0, 100.0);
      points.add(Offset(x, top + h * (1 - v / 100)));
    }

    // خط اتصال
    final linePaint = Paint()
      ..color = lineColor
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }
    canvas.drawPath(path, linePaint);

    // دایره‌ی هر نقطه
    final dotPaint = Paint()..color = lineColor;
    for (final p in points) {
      canvas.drawCircle(p, 4, dotPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChartPainter old) => true;
}
