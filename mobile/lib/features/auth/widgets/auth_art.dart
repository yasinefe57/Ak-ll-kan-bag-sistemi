import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../home/widgets/brand_art.dart';

/// Sol marka vitrini için radar halkaları, EKG nabız çizgisi ve akışkan dalgalar.
class AuthHeroBackdropPainter extends CustomPainter {
  const AuthHeroBackdropPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Üst sağda yumuşak kırmızı ışık halesi
    final glowCenter = Offset(w * 0.78, h * 0.22);
    canvas.drawCircle(
      glowCenter,
      math.max(w, h) * 0.42,
      Paint()
        ..shader = const RadialGradient(
          colors: [
            Color(0x52FF2E4D),
            Color(0x1AC8102E),
            Color(0x00C8102E),
          ],
          stops: [0.0, 0.45, 1.0],
        ).createShader(
          Rect.fromCircle(center: glowCenter, radius: math.max(w, h) * 0.42),
        ),
    );

    // Yapay zeka eşleştirme ağı — konsantrik radar halkaları
    final radarCenter = Offset(w * 0.82, h * 0.24);
    for (final radius in [68.0, 118.0, 174.0, 236.0]) {
      canvas.drawCircle(
        radarCenter,
        radius,
        Paint()
          ..color = const Color(0x1FFFFFFF)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }

    // Radar üzerindeki parlayan eşleşme noktaları
    final nodeAngles = <({double r, double angle, double dotSize})>[
      (r: 68, angle: -0.7, dotSize: 4.5),
      (r: 118, angle: 2.35, dotSize: 5.5),
      (r: 174, angle: 1.55, dotSize: 4.0),
      (r: 174, angle: 3.1, dotSize: 5.0),
      (r: 236, angle: 2.05, dotSize: 4.5),
    ];
    for (final node in nodeAngles) {
      final pos = Offset(
        radarCenter.dx + math.cos(node.angle) * node.r,
        radarCenter.dy + math.sin(node.angle) * node.r,
      );
      canvas.drawCircle(
        pos,
        node.dotSize * 2.2,
        Paint()..color = const Color(0x33FF5A70),
      );
      canvas.drawCircle(
        pos,
        node.dotSize,
        Paint()..color = const Color(0xFFFF7A8C),
      );
    }

    // Merkezde şık yarı saydam kan damlası silüeti
    final dropRect = Rect.fromCenter(
      center: radarCenter,
      width: 58,
      height: 82,
    );
    canvas.drawPath(
      dropPath(dropRect),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0x55FF6B81), Color(0x22C8102E)],
        ).createShader(dropRect),
    );

    // Yatay ince EKG nabız çizgisi (alt-orta katman)
    _drawEcgLine(canvas, size, h * 0.78);

    // Alt akışkan çift dalga
    final backWave = Path()
      ..moveTo(0, h * 0.86)
      ..cubicTo(w * 0.28, h * 0.77, w * 0.58, h * 0.94, w, h * 0.82)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(backWave, Paint()..color = const Color(0x45C8102E));

    final frontWave = Path()
      ..moveTo(0, h * 0.92)
      ..cubicTo(w * 0.34, h * 0.99, w * 0.66, h * 0.83, w, h * 0.91)
      ..lineTo(w, h)
      ..lineTo(0, h)
      ..close();
    canvas.drawPath(frontWave, Paint()..color = const Color(0x70A40B23));
  }

  void _drawEcgLine(Canvas canvas, Size size, double baseY) {
    final w = size.width;
    const amp = 26.0;
    final path = Path()..moveTo(0, baseY);
    const points = <List<double>>[
      [0.14, 0.0],
      [0.17, -0.25],
      [0.20, 0.0],
      [0.22, 0.25],
      [0.245, -1.0],
      [0.27, 0.75],
      [0.295, 0.0],
      [0.33, -0.28],
      [0.36, 0.0],
      [0.64, 0.0],
      [0.67, -0.22],
      [0.70, 0.0],
      [0.725, -0.9],
      [0.75, 0.65],
      [0.78, 0.0],
      [1.0, 0.0],
    ];
    for (final p in points) {
      path.lineTo(w * p[0], baseY + amp * p[1]);
    }

    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x40FF5C72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6
        ..strokeJoin = StrokeJoin.round
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = const Color(0x99FF7A8C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Sağ form alanına çok yumuşak modern ortam ışığı katan arka plan ressamı.
class AuthRightMeshPainter extends CustomPainter {
  const AuthRightMeshPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final topRight = Offset(size.width * 0.92, size.height * 0.08);
    canvas.drawCircle(
      topRight,
      size.width * 0.42,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x1AC8102E), Color(0x00C8102E)],
        ).createShader(
          Rect.fromCircle(center: topRight, radius: size.width * 0.42),
        ),
    );

    final bottomLeft = Offset(size.width * 0.1, size.height * 0.94);
    canvas.drawCircle(
      bottomLeft,
      size.width * 0.36,
      Paint()
        ..shader = const RadialGradient(
          colors: [Color(0x145E0C1B), Color(0x005E0C1B)],
        ).createShader(
          Rect.fromCircle(center: bottomLeft, radius: size.width * 0.36),
        ),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
