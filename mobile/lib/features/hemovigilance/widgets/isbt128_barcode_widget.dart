import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../services/isbt128_service.dart';

/// Taranabilir ISBT 128 barkod görselleştirici ve kamera/manuel doğrulama simülasyonu.
class Isbt128BarcodeCard extends StatelessWidget {
  const Isbt128BarcodeCard({
    super.key,
    required this.unit,
    this.onVerifyPressed,
    this.compact = false,
  });

  final Isbt128Unit unit;
  final VoidCallback? onVerifyPressed;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final exp =
        '${unit.expiresAt.day.toString().padLeft(2, '0')}.${unit.expiresAt.month.toString().padLeft(2, '0')}.${unit.expiresAt.year}';
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.qr_code_scanner,
                  size: 18, color: AppTheme.primaryRed),
              const SizedBox(width: 6),
              const Expanded(
                child: Text(
                  'ISBT 128 Uluslararası Ünite Etiketi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5),
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.primaryRed.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(99),
                ),
                child: Text(
                  unit.bloodGroup,
                  style: const TextStyle(
                    color: AppTheme.primaryRed,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: compact ? 38 : 48,
            width: double.infinity,
            child: RepaintBoundary(
              child: CustomPaint(
                painter: _Code128BarsPainter(seed: unit.dinWithCheck),
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: SelectableText(
              unit.fullPayload,
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 4,
            children: [
              Text(
                'Ürün: ${unit.productLabel} (${unit.productCode})',
                style: const TextStyle(
                    fontSize: 11.5, color: AppTheme.slateMuted),
              ),
              Text(
                'SKT: $exp (Julian ${unit.julianExpiry})',
                style: const TextStyle(
                    fontSize: 11.5, color: AppTheme.slateMuted),
              ),
            ],
          ),
          if (onVerifyPressed != null) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: onVerifyPressed,
                icon: const Icon(Icons.center_focus_strong_outlined, size: 17),
                label: const Text('Barkod Doğrula (Simülasyon)'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Code128BarsPainter extends CustomPainter {
  const _Code128BarsPainter({required this.seed});

  final String seed;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = AppTheme.darkNavy;
    final units = seed.codeUnits;
    final totalBars = units.length * 4 + 6;
    final step = size.width / totalBars;

    var x = 0.0;
    // Başlangıç koruma çizgileri
    canvas.drawRect(Rect.fromLTWH(x, 0, step * 1.4, size.height), paint);
    x += step * 2.4;

    for (var i = 0; i < units.length; i++) {
      final code = units[i];
      final w1 = ((code % 3) + 1) * step * 0.55;
      final gap = (((code ~/ 3) % 2) + 1) * step * 0.65;
      final w2 = (((code ~/ 7) % 3) + 1) * step * 0.55;
      if (x + w1 < size.width) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w1, size.height), paint);
      }
      x += w1 + gap;
      if (x + w2 < size.width) {
        canvas.drawRect(Rect.fromLTWH(x, 0, w2, size.height), paint);
      }
      x += w2 + step * 0.7;
    }
  }

  @override
  bool shouldRepaint(covariant _Code128BarsPainter oldDelegate) =>
      oldDelegate.seed != seed;
}

/// Kamera veya manuel girişle ISBT 128 barkod doğrulama diyaloğu.
Future<void> showIsbt128VerifyDialog(
  BuildContext context, {
  String? initialPayload,
}) async {
  final ctrl = TextEditingController(text: initialPayload ?? '');
  Isbt128ValidationResult? result = initialPayload != null
      ? Isbt128Service.validate(initialPayload)
      : null;

  await showDialog<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.qr_code_scanner, color: AppTheme.primaryRed),
            SizedBox(width: 8),
            Expanded(child: Text('ISBT 128 Barkod Doğrulama')),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Kamera taraması veya manuel DIN girişi ile uluslararası standart kontrol karakterini doğrulayın.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
              const SizedBox(height: 12),
              TextField(
                key: const Key('isbt128_verify_input'),
                controller: ctrl,
                decoration: const InputDecoration(
                  labelText: 'ISBT 128 DIN / Barkod',
                  hintText: 'Örn: G900126000412... veya tam payload',
                ),
                onChanged: (v) {
                  setState(() => result = Isbt128Service.validate(v));
                },
              ),
              const SizedBox(height: 10),
              if (result != null)
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: result!.isValid
                        ? const Color(0xFFECFDF5)
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: result!.isValid
                          ? AppTheme.successGreen
                          : AppTheme.primaryRed,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        result!.isValid
                            ? Icons.verified_outlined
                            : Icons.error_outline,
                        color: result!.isValid
                            ? AppTheme.successGreen
                            : AppTheme.primaryRed,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          result!.message,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: result!.isValid
                                ? const Color(0xFF065F46)
                                : AppTheme.primaryRedDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              final sample = Isbt128Service.generate(
                collectedAt: DateTime.now().subtract(const Duration(days: 2)),
                sequence: 412,
                bloodGroup: '0-',
              );
              ctrl.text = sample.fullPayload;
              setState(() => result = Isbt128Service.validate(ctrl.text));
            },
            child: const Text('Kamera Simüle Et'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Kapat'),
          ),
        ],
      ),
    ),
  );
}
