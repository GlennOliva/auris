import 'dart:math';
import 'package:flutter/material.dart';
import '../../theme/auris_theme.dart';

class PitchGrid extends StatelessWidget {
  /// Expected note center-line in "note space" (midi number).
  final int expectedMidi;

  /// Detected midi (null means silence/unvoiced)
  final int? detectedMidi;

  /// Visual accuracy: green/yellow/red
  final Color statusColor;

  /// If too low/high, we show arrows
  final int direction; // -1 low, 0 ok, +1 high

  const PitchGrid({
    super.key,
    required this.expectedMidi,
    required this.detectedMidi,
    required this.statusColor,
    required this.direction,
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: CustomPaint(
        painter: _PitchGridPainter(
          expectedMidi: expectedMidi,
          detectedMidi: detectedMidi,
          statusColor: statusColor,
          direction: direction,
        ),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _PitchGridPainter extends CustomPainter {
  final int expectedMidi;
  final int? detectedMidi;
  final Color statusColor;
  final int direction;

  _PitchGridPainter({
    required this.expectedMidi,
    required this.detectedMidi,
    required this.statusColor,
    required this.direction,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final bg = Paint()..color = const Color(0xFF101018);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(18)),
      bg,
    );

    // Grid lines
    final gridPaint = Paint()
      ..color = Colors.white.withOpacity(0.08)
      ..strokeWidth = 1;

    for (int i = 1; i <= 4; i++) {
      final y = size.height * (i / 5);
      canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), gridPaint);
    }

    // Expected line (center)
    final expectedLine = Paint()
      ..color = AurisTheme.gold.withOpacity(0.9)
      ..strokeWidth = 3;

    final centerY = size.height * 0.5;
    canvas.drawLine(
      Offset(18, centerY),
      Offset(size.width - 18, centerY),
      expectedLine,
    );

    // Detected dot mapped around center based on midi difference
    if (detectedMidi != null) {
      final diff = (detectedMidi! - expectedMidi).clamp(-12, 12);
      final dy = -diff * (size.height * 0.03); // 1 semitone ~ 3% height
      final dot = Paint()..color = statusColor;

      final x = size.width * 0.5;
      final y = centerY + dy;

      canvas.drawCircle(Offset(x, y), 10, dot);

      // trailing small shimmer dots
      for (int i = 1; i <= 3; i++) {
        final p = Paint()..color = statusColor.withOpacity(0.25 / i);
        canvas.drawCircle(
          Offset(x - 18 * i, y + 4 * sin(i.toDouble())),
          7 - i.toDouble(),
          p,
        );
      }
    } else {
      // Silence indicator
      final txt = TextPainter(
        text: TextSpan(
          text: 'Listening…',
          style: TextStyle(
            color: Colors.white.withOpacity(0.5),
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      txt.paint(
        canvas,
        Offset((size.width - txt.width) / 2, centerY - txt.height / 2),
      );
    }

    // Guidance arrows
    if (direction != 0) {
      final arrow = direction < 0 ? '↑' : '↓';
      final txt = TextPainter(
        text: TextSpan(
          text: arrow,
          style: TextStyle(
            color: statusColor,
            fontSize: 44,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();

      txt.paint(canvas, Offset(size.width - txt.width - 18, 18));
    }
  }

  @override
  bool shouldRepaint(covariant _PitchGridPainter oldDelegate) {
    return oldDelegate.expectedMidi != expectedMidi ||
        oldDelegate.detectedMidi != detectedMidi ||
        oldDelegate.statusColor != statusColor ||
        oldDelegate.direction != direction;
  }
}
