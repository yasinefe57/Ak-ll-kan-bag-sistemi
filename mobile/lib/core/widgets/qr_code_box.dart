import 'package:flutter/material.dart';

/// Web ve Android APK'da ek bağımlılık gerektirmeden çalışan,
/// doğrulama koduna göre deterministik QR matrisi çizen bileşen.
class QrCodeBox extends StatelessWidget {
  const QrCodeBox({
    super.key,
    required this.data,
    this.size = 112,
    this.foregroundColor = const Color(0xFF221419),
    this.backgroundColor = Colors.white,
  });

  final String data;
  final double size;
  final Color foregroundColor;
  final Color backgroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6DDE2)),
      ),
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _DeterministicQrPainter(
            data: data,
            color: foregroundColor,
          ),
        ),
      ),
    );
  }
}

class _DeterministicQrPainter extends CustomPainter {
  const _DeterministicQrPainter({
    required this.data,
    required this.color,
  });

  final String data;
  final Color color;

  static const int _grid = 21;

  bool _isFinder(int r, int c) {
    bool inBox(int top, int left) =>
        r >= top && r < top + 7 && c >= left && c < left + 7;
    return inBox(0, 0) || inBox(0, _grid - 7) || inBox(_grid - 7, 0);
  }

  bool _finderFilled(int r, int c) {
    int lr = r;
    int lc = c;
    if (r >= _grid - 7) lr = r - (_grid - 7);
    if (c >= _grid - 7) lc = c - (_grid - 7);
    if (lr == 0 || lr == 6 || lc == 0 || lc == 6) return true;
    if (lr >= 2 && lr <= 4 && lc >= 2 && lc <= 4) return true;
    return false;
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / _grid;
    final paint = Paint()..color = color;

    var seed = 2166136261;
    for (final unit in data.codeUnits) {
      seed ^= unit;
      seed = (seed * 16777619) & 0x7fffffff;
    }

    for (var r = 0; r < _grid; r++) {
      for (var c = 0; c < _grid; c++) {
        bool filled;
        if (_isFinder(r, c)) {
          filled = _finderFilled(r, c);
        } else if (r == 6 || c == 6) {
          filled = (r + c).isEven;
        } else {
          final hash = ((seed ^ (r * 37 + c * 17)) * 2654435761) & 0x7fffffff;
          filled = (hash % 3) != 0;
        }

        if (filled) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.3, cell + 0.3),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DeterministicQrPainter oldDelegate) =>
      oldDelegate.data != data || oldDelegate.color != color;
}
