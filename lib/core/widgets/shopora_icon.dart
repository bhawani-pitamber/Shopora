import 'package:flutter/material.dart';

/// Shopora's reusable shopping bag mark.
class ShoporaIcon extends StatelessWidget {
  const ShoporaIcon({
    super.key,
    required this.size,
    required this.color,
    required this.contrastColor,
  });

  final double size;
  final Color color;
  final Color contrastColor;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: CustomPaint(
      painter: _ShoporaIconPainter(color: color, contrastColor: contrastColor),
    ),
  );
}

class _ShoporaIconPainter extends CustomPainter {
  const _ShoporaIconPainter({required this.color, required this.contrastColor});

  final Color color;
  final Color contrastColor;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 100;
    canvas.save();
    canvas.scale(scale, scale);

    final bagPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final bag = Path()
      ..moveTo(18, 34)
      ..quadraticBezierTo(18, 29, 23, 29)
      ..lineTo(77, 29)
      ..quadraticBezierTo(82, 29, 82, 34)
      ..lineTo(87, 83)
      ..quadraticBezierTo(87, 91, 79, 91)
      ..lineTo(21, 91)
      ..quadraticBezierTo(13, 91, 13, 83)
      ..close();
    canvas.drawPath(bag, bagPaint);

    final handlePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round;
    final handle = Path()
      ..moveTo(34, 34)
      ..lineTo(34, 24)
      ..cubicTo(34, 5, 66, 5, 66, 24)
      ..lineTo(66, 34);
    canvas.drawPath(handle, handlePaint);

    final letter = TextPainter(
      text: TextSpan(
        text: 'S',
        style: TextStyle(
          color: contrastColor,
          fontSize: 45,
          fontWeight: FontWeight.w800,
          height: 1,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    letter.paint(canvas, Offset((100 - letter.width) / 2, 39));

    // Small sparkle gives the mark a lively retail feel.
    final sparklePaint = Paint()..color = contrastColor;
    final sparkle = Path()
      ..moveTo(82, 12)
      ..quadraticBezierTo(84, 20, 91, 22)
      ..quadraticBezierTo(84, 24, 82, 32)
      ..quadraticBezierTo(80, 24, 73, 22)
      ..quadraticBezierTo(80, 20, 82, 12)
      ..close();
    canvas.drawPath(sparkle, sparklePaint);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ShoporaIconPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.contrastColor != contrastColor;
}
