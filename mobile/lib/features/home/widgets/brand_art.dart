import 'package:flutter/material.dart';

/// Görsel dosyası gerektirmeyen, kodla çizilen marka süslemeleri.

Path dropPath(Rect r) {
  final w = r.width, h = r.height, x = r.left, y = r.top;
  return Path()
    ..moveTo(x + w / 2, y)
    ..cubicTo(x + w * .62, y + h * .22, x + w, y + h * .45, x + w, y + h * .66)
    ..cubicTo(x + w, y + h * .85, x + w * .78, y + h, x + w / 2, y + h)
    ..cubicTo(x + w * .22, y + h, x, y + h * .85, x, y + h * .66)
    ..cubicTo(x, y + h * .45, x + w * .38, y + h * .22, x + w / 2, y)
    ..close();
}

void _drawPulse(Canvas canvas, double left, double right, double y, double amp,
    Color color) {
  final w = right - left;
  final path = Path()..moveTo(left, y);
  for (final p in const [
    [.12, 0.0],
    [.16, -.3],
    [.19, 0.0],
    [.22, -1.0],
    [.25, .9],
    [.28, 0.0],
    [.66, 0.0],
    [.70, -.35],
    [.74, 0.0],
    [.78, -.95],
    [.81, .8],
    [.84, 0.0],
    [1.0, 0.0],
  ]) {
    path.lineTo(left + w * p[0], y + amp * p[1]);
  }
  canvas.drawPath(
    path,
    Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..strokeJoin = StrokeJoin.round,
  );
}

/// Karşılama alanı: kalp, kan torbası ve nabız çizgisi.
class HeroArtPainter extends CustomPainter {
  const HeroArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height;

    // Sağdaki akışkan kırmızı dalga.
    final wave = Path()
      ..moveTo(w * .5, 0)
      ..cubicTo(w * .62, h * .45, w * .72, h * .15, w * .82, h * .38)
      ..cubicTo(w * .9, h * .56, w * .96, h * .3, w, h * .25)
      ..lineTo(w, 0)
      ..close();
    canvas.drawPath(
      wave,
      Paint()
        ..shader = const LinearGradient(
          colors: [Color(0x55C8102E), Color(0xFF6E0717)],
        ).createShader(Offset.zero & size),
    );

    final c = Offset(w * .72, h * .5);
    final s = h * .42;
    final heart = Path()
      ..moveTo(c.dx, c.dy + s)
      ..cubicTo(c.dx - s * 1.9, c.dy - s * .1, c.dx - s * .8, c.dy - s * 1.45,
          c.dx, c.dy - s * .55)
      ..cubicTo(c.dx + s * .8, c.dy - s * 1.45, c.dx + s * 1.9, c.dy - s * .1,
          c.dx, c.dy + s)
      ..close();
    canvas.drawPath(heart, Paint()..color = const Color(0x40C8102E));

    _drawPulse(canvas, w * .44, w, h * .62, h * .2, const Color(0x99C8102E));

    // Kan torbası (hafif eğik).
    canvas.save();
    canvas.translate(w * .68, h * .52);
    canvas.rotate(.16);
    final bw = h * .46, bh = h * .7;
    final tube = Paint()
      ..color = const Color(0xFF8E0B20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = h * .022;
    canvas.drawPath(
      Path()
        ..moveTo(0, -bh / 2)
        ..cubicTo(0, -bh * .75, bw * .5, -bh * .6, bw * .55, -bh),
      tube,
    );
    final bag = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset.zero, width: bw, height: bh),
      Radius.circular(bw * .22),
    );
    canvas.drawShadow(Path()..addRRect(bag), Colors.black, 14, false);
    canvas.drawRRect(
      bag,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF0455A), Color(0xFFB80D28), Color(0xFF6E0717)],
        ).createShader(bag.outerRect),
    );
    final label = Rect.fromCenter(
        center: Offset(0, -bh * .04), width: bw * .72, height: bh * .4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(label, const Radius.circular(8)),
      Paint()..color = const Color(0xFFFDF7F8),
    );
    canvas.drawPath(
      dropPath(Rect.fromCenter(
          center: label.center.translate(0, -label.height * .14),
          width: label.width * .2,
          height: label.height * .42)),
      Paint()..color = const Color(0xFFC8102E),
    );
    _drawPulse(
        canvas,
        label.left + 6,
        label.right - 6,
        label.bottom - label.height * .2,
        label.height * .14,
        const Color(0xFFC8102E));
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Kartların sağ tarafındaki parlak kan damlası.
class DropArtPainter extends CustomPainter {
  const DropArtPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Rect.fromLTWH(size.width * .66, size.height * .1,
        size.width * .24, size.height * .52);
    canvas.drawCircle(
        r.center, r.height * .75, Paint()..color = const Color(0x22FF5A6E));
    canvas.drawPath(
      dropPath(r),
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(-.3, .2),
          colors: [Color(0xFFFF6B7D), Color(0xFFC8102E)],
        ).createShader(r),
    );
    final wave = Path()
      ..moveTo(0, size.height * .92)
      ..cubicTo(size.width * .35, size.height * .7, size.width * .65,
          size.height * 1.05, size.width, size.height * .72)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(wave, Paint()..color = const Color(0x40FF3B55));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Yan menünün altındaki dalgalar.
class SideWavePainter extends CustomPainter {
  const SideWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    for (final (start, color) in const [
      (.15, Color(0x88C8102E)),
      (.5, Color(0xFFA80C24)),
    ]) {
      canvas.drawPath(
        Path()
          ..moveTo(0, size.height * start)
          ..cubicTo(
              size.width * .35,
              size.height * (start + .5),
              size.width * .6,
              size.height * start,
              size.width,
              size.height * (start - .1))
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close(),
        Paint()..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
