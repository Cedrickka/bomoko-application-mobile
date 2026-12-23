import 'package:flutter/material.dart';

class BomokoPasswordEye extends StatelessWidget {
  const BomokoPasswordEye({
    super.key,
    required this.visible,
    required this.onPressed,
    this.tooltip,
  });

  final bool visible;
  final VoidCallback? onPressed;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final color =
        IconTheme.of(context).color ?? Theme.of(context).colorScheme.primary;
    return IconButton(
      tooltip: tooltip ?? (visible ? 'Masquer' : 'Afficher'),
      onPressed: onPressed,
      icon: CustomPaint(
        painter: _BomokoEyePainter(color: color, slashed: visible),
        size: const Size(28, 22),
      ),
    );
  }
}

class _BomokoEyePainter extends CustomPainter {
  const _BomokoEyePainter({required this.color, required this.slashed});

  final Color color;
  final bool slashed;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 2.2;
    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    final eye = Path()
      ..moveTo(size.width * .06, size.height * .52)
      ..cubicTo(
        size.width * .22,
        size.height * .08,
        size.width * .78,
        size.height * .08,
        size.width * .94,
        size.height * .52,
      )
      ..cubicTo(
        size.width * .78,
        size.height * .92,
        size.width * .22,
        size.height * .92,
        size.width * .06,
        size.height * .52,
      );
    canvas.drawPath(eye, stroke);
    canvas.drawCircle(
      Offset(size.width * .5, size.height * .52),
      size.height * .18,
      fill,
    );

    if (slashed) {
      canvas.drawLine(
        Offset(size.width * .86, size.height * .02),
        Offset(size.width * .16, size.height * .98),
        stroke..strokeWidth = 2.7,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BomokoEyePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.slashed != slashed;
}
