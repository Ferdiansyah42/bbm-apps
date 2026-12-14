import 'package:material_ui/material_ui.dart';

/// Background dekoratif modern dengan satu warna solid cerah + garis ombak vektor halus.
class MaritimeMeshBackground extends StatelessWidget {
  final Widget child;
  final Color backgroundColor;
  final bool showWaveLines;

  const MaritimeMeshBackground({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xFF0D9488),
    this.showWaveLines = true,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // 1. Satu warna solid bersih (tanpa gradasi)
        Positioned.fill(
          child: ColoredBox(color: backgroundColor),
        ),

        // 2. Garis ombak vektor tipis minimalis
        if (showWaveLines)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _MinimalWaveLinesPainter(),
              ),
            ),
          ),

        // 3. Konten utama
        child,
      ],
    );
  }
}

class _MinimalWaveLinesPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint1 = Paint()
      ..color = Colors.white.withValues(alpha: 0.08)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final paint2 = Paint()
      ..color = Colors.white.withValues(alpha: 0.05)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;

    final path1 = Path()
      ..moveTo(0, size.height * 0.72)
      ..cubicTo(
        size.width * 0.28,
        size.height * 0.56,
        size.width * 0.62,
        size.height * 0.88,
        size.width,
        size.height * 0.64,
      );

    final path2 = Path()
      ..moveTo(0, size.height * 0.86)
      ..cubicTo(
        size.width * 0.34,
        size.height * 0.68,
        size.width * 0.68,
        size.height * 0.98,
        size.width,
        size.height * 0.78,
      );

    final circlePaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    canvas.drawPath(path1, paint1);
    canvas.drawPath(path2, paint2);
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.28),
      56,
      circlePaint,
    );
    canvas.drawCircle(
      Offset(size.width * 0.92, size.height * 0.28),
      84,
      circlePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
