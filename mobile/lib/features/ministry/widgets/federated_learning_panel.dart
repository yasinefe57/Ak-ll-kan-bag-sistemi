import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/federated_learning_models.dart';
import '../services/federated_learning_service.dart';

/// Bakanlık Komuta Merkezi — Sıfır Veri Paylaşımlı Federe Öğrenme
/// (Federated Learning & Differential Privacy) İzleme Paneli.
class FederatedLearningPanel extends ConsumerWidget {
  const FederatedLearningPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flState = ref.watch(federatedLearningProvider);
    final notifier = ref.read(federatedLearningProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('federated_learning_summary_card'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.successGreen.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.security_outlined,
                        color: AppTheme.successGreen,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sıfır Veri Paylaşımlı AI (Federated Learning)',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Ham hasta verisi hastaneden çıkmaz; yalnızca anonim model ağırlıkları + DP gürültüsü iletilir.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                // Canlı Mimari Akış Şeması (Aktif aşama vurgulu)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F3F7),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _ArchStepBadge(
                        icon: Icons.local_hospital_outlined,
                        text: '1. Yerel Hastane Sunucusu (PII Çıkmaz)',
                        isActive: flState.isTrainingRound &&
                            flState.trainingStageIndex == 1,
                      ),
                      const Icon(Icons.arrow_forward, size: 16),
                      _ArchStepBadge(
                        icon: Icons.lock_outline,
                        text: '2. Anonim Ağırlık + Differential Privacy',
                        isActive: flState.isTrainingRound &&
                            flState.trainingStageIndex == 2,
                      ),
                      const Icon(Icons.arrow_forward, size: 16),
                      _ArchStepBadge(
                        icon: Icons.account_balance_outlined,
                        text: '3. Ulusal Federe Toplayıcı',
                        isActive: flState.isTrainingRound &&
                            flState.trainingStageIndex == 3,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    _kpiBox('Eğitim Turu', 'Round #${flState.currentRound}'),
                    _kpiBox(
                      'Küresel Doğruluk',
                      '%${flState.globalAccuracyPercent}',
                    ),
                    _kpiBox(
                      'Gizlilik Bütçesi (ε)',
                      '${flState.consumedEpsilon} / ${flState.totalPrivacyBudgetEpsilon}',
                    ),
                    _kpiBox(
                      'Aktif Hastane Düğümü',
                      '${flState.includedNodeCount} / ${flState.nodes.length}',
                    ),
                    _kpiBox(
                      'Ham PII İfşası',
                      flState.zeroRawDataShared ? '0 Kayıt (KVKK OK)' : 'Uyarı',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Differential Privacy Bütçe Kullanımı (%${(flState.privacyUsageRatio * 100).round()})',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: flState.privacyUsageRatio,
                  minHeight: 8,
                  borderRadius: BorderRadius.circular(99),
                  backgroundColor: const Color(0xFFEAE4EA),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(height: 14),
                // Kompakt Eğitim Doğruluk Grafiği (Round 1 -> Güncel Round)
                Container(
                  key: const Key('federated_accuracy_chart'),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppTheme.borderLight),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.show_chart_rounded,
                            size: 16,
                            color: AppTheme.successGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Eğitim Doğruluk Grafiği (Round 1 → Round #${flState.currentRound})',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                          ),
                          Text(
                            '%${flState.globalAccuracyPercent}',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: AppTheme.successGreen,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        height: 92,
                        width: double.infinity,
                        child: CustomPaint(
                          painter: _AccuracyLineChartPainter(
                            points: flState.accuracyHistory,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // 3 Aşamalı Canlı İlerleme Animasyonu
                if (flState.isTrainingRound &&
                    flState.trainingStageLabel != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('federated_training_progress_card'),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFF3B82F6)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Color(0xFF1D4ED8),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Aşama ${flState.trainingStageIndex}/3: ${flState.trainingStageLabel}',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF1E3A8A),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: flState.trainingStageIndex / 3.0,
                          minHeight: 7,
                          borderRadius: BorderRadius.circular(99),
                          color: const Color(0xFF1D4ED8),
                          backgroundColor: const Color(0xFFDBEAFE),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  key: const Key('federated_run_round_btn'),
                  onPressed: (flState.isTrainingRound ||
                          flState.includedNodeCount == 0)
                      ? null
                      : () async {
                          final ok =
                              await notifier.runAnimatedTrainingRound();
                          if (ok && context.mounted) {
                            final updated =
                                ref.read(federatedLearningProvider);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(
                                  'Federe Öğrenme Tur #${updated.currentRound} tamamlandı • Küresel Doğruluk: %${updated.globalAccuracyPercent} (0 ham veri transferi).',
                                ),
                              ),
                            );
                          }
                        },
                  icon: Icon(
                    flState.isTrainingRound
                        ? Icons.sync
                        : Icons.play_circle_outline,
                  ),
                  label: Text(
                    flState.isTrainingRound
                        ? 'Eğitim Turu Yürütülüyor (${flState.trainingStageIndex}/3)...'
                        : flState.includedNodeCount == 0
                            ? 'En Az 1 Hastane Düğümü Seçin'
                            : 'Yeni Eğitim Turu Çalıştır (Simülasyon)',
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        for (final node in flState.nodes)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Opacity(
              opacity: node.includedInRound ? 1.0 : 0.55,
              child: Card(
                key: Key('fl_node_${node.id}'),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(
                    color: node.includedInRound
                        ? AppTheme.borderLight
                        : AppTheme.slateMuted.withValues(alpha: 0.4),
                  ),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.dns_outlined,
                        color: node.includedInRound
                            ? AppTheme.darkNavy
                            : AppTheme.slateMuted,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${node.hospitalName} (${node.city})',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              node.includedInRound
                                  ? 'Yerel Veri: ${node.localDatasetSize} kayıt • Ağırlık: ${node.weightPayloadKb} KB • ε=${node.epsilonSpent} • ${node.status.label}'
                                  : 'Pasif (Tura Hariç) — Sonraki küresel birleştirmeye dahil edilmeyecek',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppTheme.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '%${node.localAccuracyPercent}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                              color: node.includedInRound
                                  ? AppTheme.successGreen
                                  : AppTheme.slateMuted,
                            ),
                          ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Text(
                                'Tura Dahil',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.slateMuted,
                                ),
                              ),
                              Switch(
                                key: Key('fl_toggle_${node.id}'),
                                value: node.includedInRound,
                                activeColor: AppTheme.successGreen,
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                                onChanged: flState.isTrainingRound
                                    ? null
                                    : (v) => notifier.toggleNodeInclusion(
                                          node.id,
                                          v,
                                        ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _kpiBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppTheme.primaryRed.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: AppTheme.darkNavy,
            ),
          ),
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.slateMuted),
          ),
        ],
      ),
    );
  }
}

class _ArchStepBadge extends StatelessWidget {
  const _ArchStepBadge({
    required this.icon,
    required this.text,
    this.isActive = false,
  });

  final IconData icon;
  final String text;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: isActive ? const Color(0xFFEFF6FF) : Colors.white,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: isActive ? const Color(0xFF2563EB) : AppTheme.borderLight,
          width: isActive ? 1.5 : 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color: isActive ? const Color(0xFF1D4ED8) : AppTheme.primaryRed,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isActive ? const Color(0xFF1E3A8A) : AppTheme.darkNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccuracyLineChartPainter extends CustomPainter {
  _AccuracyLineChartPainter({required this.points});

  final List<FederatedAccuracyPoint> points;

  @override
  void paint(Canvas canvas, Size size) {
    if (points.length < 2) return;

    const padLeft = 28.0;
    const padRight = 14.0;
    const padTop = 10.0;
    const padBottom = 18.0;
    final chartW = (size.width - padLeft - padRight).clamp(20.0, size.width);
    final chartH = (size.height - padTop - padBottom).clamp(20.0, size.height);

    final minAcc = points.map((p) => p.accuracyPercent).reduce(math.min) - 2.0;
    final maxAcc =
        math.max(98.0, points.map((p) => p.accuracyPercent).reduce(math.max) + 1.0);
    final accRange = (maxAcc - minAcc).clamp(5.0, 40.0);

    // Yatay kılavuz çizgileri
    final gridPaint = Paint()
      ..color = const Color(0xFFE2E8F0)
      ..strokeWidth = 1;
    for (var i = 0; i <= 2; i++) {
      final y = padTop + (chartH / 2) * i;
      canvas.drawLine(
        Offset(padLeft, y),
        Offset(padLeft + chartW, y),
        gridPaint,
      );
      final labelVal = (maxAcc - (accRange / 2) * i).round();
      final tp = TextPainter(
        text: TextSpan(
          text: '%$labelVal',
          style: const TextStyle(
            fontSize: 9,
            color: AppTheme.slateMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(0, y - tp.height / 2));
    }

    final path = Path();
    final fillPath = Path();
    final coords = <Offset>[];

    for (var i = 0; i < points.length; i++) {
      final t = i / (points.length - 1);
      final x = padLeft + t * chartW;
      final normY = (points[i].accuracyPercent - minAcc) / accRange;
      final y = padTop + chartH - (normY * chartH);
      coords.add(Offset(x, y));

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, padTop + chartH);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(coords.last.dx, padTop + chartH);
    fillPath.close();

    final fillPaint = Paint()
      ..color = AppTheme.successGreen.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    canvas.drawPath(fillPath, fillPaint);

    final linePaint = Paint()
      ..color = AppTheme.successGreen
      ..strokeWidth = 2.4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(path, linePaint);

    final dotPaint = Paint()..color = AppTheme.successGreen;
    for (final c in coords) {
      canvas.drawCircle(c, 3.2, dotPaint);
    }

    // X ekseni başlangıç ve bitiş tur etiketleri
    void drawRoundLabel(String text, double x) {
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontSize: 9.5,
            color: AppTheme.slateMuted,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(
        canvas,
        Offset((x - tp.width / 2).clamp(padLeft, size.width - tp.width),
            padTop + chartH + 4),
      );
    }

    drawRoundLabel('R${points.first.round}', coords.first.dx);
    drawRoundLabel('R${points.last.round}', coords.last.dx);
  }

  @override
  bool shouldRepaint(covariant _AccuracyLineChartPainter oldDelegate) {
    return oldDelegate.points != points;
  }
}
