import 'dart:math' as math;

import 'package:flutter/material.dart';

class AyPatiPalette {
  static const Color background = Color(0xFFFDF6F2);
  static const Color logo = Color(0xFFC96940);
  static const Color accent = Color(0xFF4490AD);
  static const Color text = Color(0xFF5A3428);
  static const Color white = Colors.white;

  const AyPatiPalette._();
}

class PatiliDostlarLogo extends StatelessWidget {
  final double size;
  final bool showWordmark;
  final bool showSlogan;

  const PatiliDostlarLogo({
    super.key,
    required this.size,
    this.showWordmark = true,
    this.showSlogan = false,
  });

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Semantics(
        image: true,
        label: 'Patİzi logosu',
        child: ExcludeSemantics(
          child: CustomPaint(
            size: Size(size, size * 0.88),
            painter: _PatiliDostlarLogoPainter(),
          ),
        ),
      ),
      if (showWordmark) ...[
        const SizedBox(height: 4),
        _buildWordmark(size * 0.22),
      ],
      if (showSlogan) ...[
        const SizedBox(height: 6),
        Text(
          'Her pati için sevgiyle, sağlıkla.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: AyPatiPalette.text,
            fontSize: size * 0.108,
            height: 1.25,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    ],
  );

  Widget _buildWordmark(double fontSize) {
    final wordmarkStyle = TextStyle(
      color: AyPatiPalette.logo,
      fontSize: fontSize,
      height: 1.05,
      fontWeight: FontWeight.w800,
      letterSpacing: 0.2,
    );
    return Semantics(
      label: 'Patİzi',
      child: ExcludeSemantics(
        child: Text.rich(
          TextSpan(
            children: [
              const TextSpan(text: 'Pat'),
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: SizedBox(
                  width: fontSize * 0.3,
                  height: fontSize * 1.12,
                  child: Stack(
                    alignment: Alignment.bottomCenter,
                    children: [
                      Text('I', style: wordmarkStyle),
                      Positioned(
                        top: 0,
                        child: SizedBox(
                          width: fontSize * 0.28,
                          height: fontSize * 0.24,
                          child: CustomPaint(
                            painter: _PawDotPainter(AyPatiPalette.logo),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const TextSpan(text: 'zi'),
            ],
          ),
          textAlign: TextAlign.center,
          style: wordmarkStyle,
        ),
      ),
    );
  }
}

class _PawDotPainter extends CustomPainter {
  final Color color;

  const _PawDotPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    canvas
      ..drawOval(
        Rect.fromCenter(
          center: Offset(size.width * 0.5, size.height * 0.68),
          width: size.width * 0.42,
          height: size.height * 0.42,
        ),
        paint,
      )
      ..drawCircle(
        Offset(size.width * 0.17, size.height * 0.29),
        size.width * 0.1,
        paint,
      )
      ..drawCircle(
        Offset(size.width * 0.39, size.height * 0.13),
        size.width * 0.1,
        paint,
      )
      ..drawCircle(
        Offset(size.width * 0.61, size.height * 0.13),
        size.width * 0.1,
        paint,
      )
      ..drawCircle(
        Offset(size.width * 0.83, size.height * 0.29),
        size.width * 0.1,
        paint,
      );
  }

  @override
  bool shouldRepaint(covariant _PawDotPainter oldDelegate) =>
      oldDelegate.color != color;
}

class PatiliDostlarIllustration extends StatelessWidget {
  final double height;

  const PatiliDostlarIllustration({super.key, required this.height});

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: height,
    child: Semantics(
      image: true,
      label: 'Birlikte duran sevimli kedi ve köpek çizimi',
      child: ExcludeSemantics(child: CustomPaint(painter: _PetPairPainter())),
    ),
  );
}

class AyPatiLaunchBackdrop extends StatelessWidget {
  const AyPatiLaunchBackdrop({super.key});

  @override
  Widget build(BuildContext context) => const CustomPaint(
    painter: _AyPatiLaunchBackdropPainter(),
    child: SizedBox.expand(),
  );
}

class _PatiliDostlarLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const designSize = Size(120, 106);
    final scale = math.min(
      size.width / designSize.width,
      size.height / designSize.height,
    );
    canvas
      ..save()
      ..translate(
        (size.width - designSize.width * scale) / 2,
        (size.height - designSize.height * scale) / 2,
      )
      ..scale(scale);

    final heartLeft = Path()
      ..moveTo(60, 91)
      ..cubicTo(48, 80, 18, 57, 18, 34)
      ..cubicTo(18, 17, 36, 10, 48, 21)
      ..cubicTo(54, 25, 58, 29, 60, 34);
    final heartRight = Path()
      ..moveTo(60, 91)
      ..cubicTo(72, 80, 102, 57, 102, 34)
      ..cubicTo(102, 17, 84, 10, 72, 21)
      ..cubicTo(66, 25, 62, 29, 60, 34);
    final leftStroke = Paint()
      ..color = AyPatiPalette.logo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final rightStroke = Paint()
      ..color = AyPatiPalette.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas
      ..drawPath(heartLeft, leftStroke)
      ..drawPath(heartRight, rightStroke);

    _drawCat(canvas);
    _drawDog(canvas);
    _drawSmallHeart(canvas, const Offset(60, 78), 5.2);
    canvas.restore();
  }

  void _drawCat(Canvas canvas) {
    final fur = Paint()..color = AyPatiPalette.logo;
    final face = Path()
      ..moveTo(34, 52)
      ..lineTo(35, 36)
      ..lineTo(45, 43)
      ..quadraticBezierTo(50, 40, 55, 43)
      ..lineTo(65, 36)
      ..lineTo(66, 52)
      ..quadraticBezierTo(65, 65, 50, 67)
      ..quadraticBezierTo(35, 65, 34, 52)
      ..close();
    canvas.drawPath(face, fur);

    final ear = Paint()..color = AyPatiPalette.accent;
    canvas
      ..drawCircle(const Offset(44, 49), 1.4, ear)
      ..drawCircle(const Offset(56, 49), 1.4, ear);
    _drawSmile(canvas, const Offset(50, 55), AyPatiPalette.background);
  }

  void _drawDog(Canvas canvas) {
    final ear = Paint()..color = AyPatiPalette.accent;
    final fur = Paint()..color = AyPatiPalette.accent;
    canvas
      ..drawOval(const Rect.fromLTWH(62, 43, 9, 21), ear)
      ..drawOval(const Rect.fromLTWH(79, 43, 9, 21), ear)
      ..drawOval(const Rect.fromLTWH(64, 40, 23, 29), fur);

    final features = Paint()..color = AyPatiPalette.text;
    final muzzle = Paint()..color = AyPatiPalette.background;
    canvas
      ..drawCircle(const Offset(71, 52), 1.3, features)
      ..drawCircle(const Offset(80, 52), 1.3, features)
      ..drawOval(const Rect.fromLTWH(72, 56, 8, 7), muzzle)
      ..drawCircle(const Offset(76, 57), 1.5, features);
    _drawSmile(canvas, const Offset(76, 59), AyPatiPalette.text);
  }

  void _drawSmile(Canvas canvas, Offset center, Color color) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(
        Rect.fromCenter(center: center, width: 5, height: 3.8),
        0.15,
        1.2,
        false,
        line,
      )
      ..drawArc(
        Rect.fromCenter(center: center, width: 5, height: 3.8),
        1.78,
        1.2,
        false,
        line,
      );
  }

  void _drawSmallHeart(Canvas canvas, Offset center, double radius) {
    final path = Path()
      ..moveTo(center.dx, center.dy + radius)
      ..cubicTo(
        center.dx - radius * 2.2,
        center.dy - radius * 0.4,
        center.dx - radius * 1.1,
        center.dy - radius * 1.8,
        center.dx,
        center.dy - radius * 0.7,
      )
      ..cubicTo(
        center.dx + radius * 1.1,
        center.dy - radius * 1.8,
        center.dx + radius * 2.2,
        center.dy - radius * 0.4,
        center.dx,
        center.dy + radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = AyPatiPalette.logo);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _PetPairPainter extends CustomPainter {
  const _PetPairPainter();

  @override
  void paint(Canvas canvas, Size size) {
    const designSize = Size(320, 230);
    final scale = math.min(
      size.width / designSize.width,
      size.height / designSize.height,
    );
    canvas
      ..save()
      ..translate(
        (size.width - designSize.width * scale) / 2,
        (size.height - designSize.height * scale) / 2,
      )
      ..scale(scale);
    canvas
      ..translate(designSize.width, 0)
      ..scale(-1, 1);

    canvas
      ..drawCircle(
        const Offset(104, 119),
        89,
        Paint()..color = AyPatiPalette.accent.withValues(alpha: 0.22),
      )
      ..drawCircle(
        const Offset(220, 118),
        88,
        Paint()..color = AyPatiPalette.logo.withValues(alpha: 0.17),
      )
      ..drawOval(
        const Rect.fromLTWH(56, 190, 208, 22),
        Paint()..color = AyPatiPalette.text.withValues(alpha: 0.08),
      );

    _drawCat(canvas);
    _drawDog(canvas);
    _drawSmallHeart(canvas, const Offset(160, 112), 7);
    canvas.restore();
  }

  void _drawCat(Canvas canvas) {
    final fur = Paint()..color = const Color(0xFF766E67);
    final lightFur = Paint()..color = const Color(0xFFAAA198);
    final chest = Paint()..color = AyPatiPalette.background;

    final tail = Path()
      ..moveTo(81, 182)
      ..cubicTo(49, 189, 43, 159, 59, 149);
    canvas.drawPath(
      tail,
      Paint()
        ..color = fur.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 12
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(62, 120, 92, 83),
        const Radius.circular(38),
      ),
      fur,
    );
    canvas.drawOval(const Rect.fromLTWH(84, 144, 48, 58), chest);

    final head = Path()
      ..moveTo(61, 100)
      ..lineTo(66, 49)
      ..lineTo(91, 68)
      ..quadraticBezierTo(108, 61, 124, 68)
      ..lineTo(149, 49)
      ..lineTo(154, 100)
      ..quadraticBezierTo(152, 137, 108, 143)
      ..quadraticBezierTo(64, 137, 61, 100)
      ..close();
    canvas
      ..drawPath(head, fur)
      ..drawCircle(const Offset(78, 60), 7, lightFur)
      ..drawCircle(const Offset(137, 60), 7, lightFur)
      ..drawCircle(const Offset(90, 99), 3.2, chest)
      ..drawCircle(const Offset(124, 99), 3.2, chest)
      ..drawOval(const Rect.fromLTWH(97, 108, 22, 16), chest)
      ..drawCircle(
        const Offset(108, 110),
        3.4,
        Paint()..color = AyPatiPalette.logo,
      );
    final stripes = Paint()
      ..color = const Color(0xFF5F5852)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawLine(const Offset(83, 73), const Offset(91, 83), stripes)
      ..drawLine(const Offset(108, 68), const Offset(108, 81), stripes)
      ..drawLine(const Offset(133, 73), const Offset(125, 83), stripes);
    _drawSmile(canvas, const Offset(108, 114), AyPatiPalette.text);
  }

  void _drawDog(Canvas canvas) {
    final fur = Paint()..color = AyPatiPalette.logo;
    final ear = Paint()..color = const Color(0xFFC9824B);
    final muzzle = Paint()..color = AyPatiPalette.background;
    final eyes = Paint()..color = AyPatiPalette.text;

    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          const Rect.fromLTWH(174, 127, 92, 76),
          const Radius.circular(36),
        ),
        fur,
      )
      ..drawOval(const Rect.fromLTWH(173, 64, 26, 61), ear)
      ..drawOval(const Rect.fromLTWH(242, 64, 26, 61), ear)
      ..drawOval(const Rect.fromLTWH(184, 59, 74, 82), fur)
      ..drawCircle(const Offset(205, 98), 3.2, eyes)
      ..drawCircle(const Offset(237, 98), 3.2, eyes)
      ..drawOval(const Rect.fromLTWH(208, 107, 28, 23), muzzle)
      ..drawCircle(const Offset(222, 113), 4, eyes);
    _drawSmile(canvas, const Offset(222, 118), AyPatiPalette.text);
  }

  void _drawSmile(Canvas canvas, Offset center, Color color) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    canvas
      ..drawArc(
        Rect.fromCenter(center: center, width: 13, height: 9),
        0.15,
        1.2,
        false,
        line,
      )
      ..drawArc(
        Rect.fromCenter(center: center, width: 13, height: 9),
        1.78,
        1.2,
        false,
        line,
      );
  }

  void _drawSmallHeart(Canvas canvas, Offset center, double radius) {
    final path = Path()
      ..moveTo(center.dx, center.dy + radius)
      ..cubicTo(
        center.dx - radius * 2.2,
        center.dy - radius * 0.4,
        center.dx - radius * 1.1,
        center.dy - radius * 1.8,
        center.dx,
        center.dy - radius * 0.7,
      )
      ..cubicTo(
        center.dx + radius * 1.1,
        center.dy - radius * 1.8,
        center.dx + radius * 2.2,
        center.dy - radius * 0.4,
        center.dx,
        center.dy + radius,
      )
      ..close();
    canvas.drawPath(path, Paint()..color = AyPatiPalette.logo);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _AyPatiLaunchBackdropPainter extends CustomPainter {
  const _AyPatiLaunchBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final wave = Path()
      ..moveTo(0, size.height * 0.91)
      ..cubicTo(
        size.width * 0.24,
        size.height * 0.82,
        size.width * 0.57,
        size.height * 0.97,
        size.width,
        size.height * 0.86,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      wave,
      Paint()..color = AyPatiPalette.accent.withValues(alpha: 0.12),
    );

    final softWave = Path()
      ..moveTo(0, size.height * 0.96)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.88,
        size.width * 0.72,
        size.height,
        size.width,
        size.height * 0.92,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      softWave,
      Paint()..color = AyPatiPalette.accent.withValues(alpha: 0.07),
    );

    _drawPaw(canvas, Offset(size.width * 0.12, size.height * 0.2), 0.75);
    _drawPaw(canvas, Offset(size.width * 0.88, size.height * 0.34), 0.6);
    _drawPaw(canvas, Offset(size.width * 0.13, size.height * 0.69), 0.55);
    _drawPaw(canvas, Offset(size.width * 0.86, size.height * 0.7), 0.68);
    _drawHeart(canvas, Offset(size.width * 0.2, size.height * 0.42), 0.7);
    _drawHeart(canvas, Offset(size.width * 0.82, size.height * 0.53), 0.55);
  }

  void _drawPaw(Canvas canvas, Offset center, double scale) {
    final paint = Paint()..color = AyPatiPalette.accent.withValues(alpha: 0.12);
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..rotate(-0.2)
      ..scale(scale);
    canvas
      ..drawOval(
        Rect.fromCenter(center: const Offset(-7, -4), width: 5, height: 7),
        paint,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(-2.5, -8), width: 5, height: 7),
        paint,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(3, -8), width: 5, height: 7),
        paint,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(7, -4), width: 5, height: 7),
        paint,
      )
      ..drawOval(
        Rect.fromCenter(center: const Offset(0, 3), width: 15, height: 11),
        paint,
      )
      ..restore();
  }

  void _drawHeart(Canvas canvas, Offset center, double scale) {
    final heart = Path()
      ..moveTo(0, 7)
      ..cubicTo(-13, -1, -8, -9, 0, -4)
      ..cubicTo(8, -9, 13, -1, 0, 7)
      ..close();
    canvas
      ..save()
      ..translate(center.dx, center.dy)
      ..scale(scale)
      ..drawPath(
        heart,
        Paint()..color = AyPatiPalette.logo.withValues(alpha: 0.18),
      )
      ..restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
