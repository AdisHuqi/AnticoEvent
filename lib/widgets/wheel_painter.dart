import 'dart:math';
import 'package:flutter/material.dart';
import '../models/reward.dart';
import '../theme/app_colors.dart';

class WheelPainter extends CustomPainter {
  final int? segments;
  final List<Reward>? rewards;
  final List<Color>? colors;

  WheelPainter({this.segments, this.rewards, this.colors});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;

    final palette = colors ??
        [
          AppColors.primaryOrange,
          AppColors.orange40,
          AppColors.orange30,
          AppColors.orange20,
          AppColors.darkGray,
          AppColors.orange30,
        ];

    // Use rewards if provided, otherwise use segments
    final rawCount = rewards?.length ?? segments ?? 6;
    final count = rawCount <= 0 ? 1 : rawCount;
    final anglePerSlice = (2 * pi) / count;

    for (int i = 0; i < count; i++) {
      final startAngle = i * anglePerSlice;
      final sweepAngle = anglePerSlice;

      // Draw slice
      final sliceColor = palette[i % palette.length];
      final paint = Paint()
        ..color = sliceColor
        ..style = PaintingStyle.fill;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw outer border
      final borderPaint = Paint()
        ..color = AppColors.black.withOpacity(0.5)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        borderPaint,
      );

      // Draw separator line between slices
      final separatorPaint = Paint()
        ..color = AppColors.black.withOpacity(0.6)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2;

      final separatorStart = center;
      final separatorEnd = Offset(
        center.dx + radius * cos(startAngle),
        center.dy + radius * sin(startAngle),
      );
      canvas.drawLine(separatorStart, separatorEnd, separatorPaint);

      // Draw label (reward name) if rewards provided
      if (rewards != null && i < rewards!.length) {
        final angle = startAngle + sweepAngle / 2;
        final labelRadius = radius * 0.65;
        final labelX = center.dx + labelRadius * cos(angle);
        final labelY = center.dy + labelRadius * sin(angle);

        final textPainter = TextPainter(
          text: TextSpan(
            text: rewards![i].name.replaceAll(' ', '\n'),
            style: TextStyle(
              color: AppColors.black,
              fontSize: 10,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  color: AppColors.white.withOpacity(0.35),
                  blurRadius: 3,
                ),
              ],
            ),
          ),
          textDirection: TextDirection.ltr,
        );

        textPainter.layout();
        textPainter.paint(
          canvas,
          Offset(
            labelX - textPainter.width / 2,
            labelY - textPainter.height / 2,
          ),
        );
      }
    }
  }

  @override
  bool shouldRepaint(WheelPainter oldDelegate) =>
      oldDelegate.rewards != rewards || oldDelegate.segments != segments;
}
