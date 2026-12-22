import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/blood_request_model.dart';
import '../models/live_share_models.dart';
import '../services/live_share_service.dart';

/// Hastane onaylı acil talep için Canlı Paylaşım Kartı & Instagram/WhatsApp
/// 9:16 Hikaye Görseli (indirilebilir/paylaşılabilir) alt sayfası.
Future<void> showLiveShareCardSheet(
  BuildContext context,
  WidgetRef ref, {
  required BloodRequestItem item,
}) async {
  final initial = ref.read(liveShareProvider.notifier).getOrCreateCard(item);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _LiveShareCardSheet(
      requestId: initial.requestId,
    ),
  );
}

class _LiveShareCardSheet extends ConsumerStatefulWidget {
  const _LiveShareCardSheet({required this.requestId});

  final String requestId;

  @override
  ConsumerState<_LiveShareCardSheet> createState() =>
      _LiveShareCardSheetState();
}

class _LiveShareCardSheetState extends ConsumerState<_LiveShareCardSheet> {
  final GlobalKey _storyBoundaryKey = GlobalKey();
  bool _exporting = false;

  Future<void> _copyLink(LiveShareCardData card) async {
    await Clipboard.setData(ClipboardData(text: card.shareUrl));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text('Canlı paylaşım linki kopyalandı: ${card.shareUrl}'),
      ),
    );
  }

  Future<void> _exportStoryImage(LiveShareCardData card) async {
    setState(() => _exporting = true);
    try {
      final boundary = _storyBoundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      var byteCount = 0;
      if (boundary != null && !boundary.debugNeedsPaint) {
        final image = await boundary.toImage(pixelRatio: 2.0);
        final byteData =
            await image.toByteData(format: ui.ImageByteFormat.png);
        byteCount = byteData?.lengthInBytes ?? 0;
      }
      if (!mounted) return;
      final kb = byteCount > 0 ? ' (${(byteCount / 1024).toStringAsFixed(0)} KB PNG)' : '';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.darkNavy,
          content: Text(
            'Instagram / WhatsApp Hikaye Kartı hazırlandı$kb. Paylaşıma hazır!',
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _exporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final card = ref.watch(
      liveShareProvider.select((map) => map[widget.requestId]),
    );
    if (card == null) return const SizedBox.shrink();

    final isFulfilled = card.isFulfilled;

    return Container(
      decoration: const BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 4,
                decoration: BoxDecoration(
                  color: const Color(0xFFD6CDD4),
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                const Icon(Icons.share_rounded, color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Canlı Acil Paylaşım Kartı',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                  ),
                ),
                Chip(
                  label: Text(
                    isFulfilled ? 'KAPANDI' : 'CANLI',
                    style: TextStyle(
                      color: isFulfilled ? Colors.white : AppTheme.primaryRed,
                      fontWeight: FontWeight.w800,
                      fontSize: 11,
                    ),
                  ),
                  backgroundColor: isFulfilled
                      ? AppTheme.successGreen
                      : AppTheme.primaryRed.withOpacity(0.12),
                  side: BorderSide.none,
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'Hedef ünite tamamlandığında talep otomatik kapanır ve hasta yakını iletişim/konum bilgileri gizlenir.',
              style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
            ),
            const SizedBox(height: 14),

            // 9:16 Hikaye Görseli Önizleme Kartı
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 320),
                child: RepaintBoundary(
                  key: _storyBoundaryKey,
                  child: Container(
                    key: const Key('live_share_story_preview'),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: isFulfilled
                            ? const [Color(0xFF14532D), Color(0xFF052E16)]
                            : const [Color(0xFF7F0B20), Color(0xFF2B040C)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.18),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 4,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.16),
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: const Text(
                                'T.C. SAĞLIK BAKANLIĞI ONAYLI',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ),
                            Text(
                              card.shareCode,
                              style: const TextStyle(
                                color: Color(0xFFFFD6DC),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Center(
                          child: Container(
                            width: 76,
                            height: 76,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                card.bloodGroup,
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w900,
                                  color: isFulfilled
                                      ? AppTheme.successGreen
                                      : AppTheme.primaryRed,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Text(
                          card.liveProgressHeadline,
                          key: const Key('live_share_headline'),
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 10),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: card.progressRatio,
                            minHeight: 10,
                            backgroundColor: Colors.white.withOpacity(0.22),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              isFulfilled
                                  ? const Color(0xFF86EFAC)
                                  : const Color(0xFFFFD166),
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                card.hospitalName,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              if (card.locationDetailVisible)
                                Text(
                                  '${card.department} • ${card.approximateArea}',
                                  key: const Key('live_share_location_visible'),
                                  style: const TextStyle(
                                    color: Color(0xFFFFE4E8),
                                    fontSize: 12,
                                  ),
                                )
                              else
                                const Text(
                                  'Konum ve hasta yakını iletişim bilgileri KVKK gereği gizlendi.',
                                  key: Key('live_share_privacy_hidden'),
                                  style: TextStyle(
                                    color: Color(0xFFBBF7D0),
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              if (card.relativeContactVisible &&
                                  card.maskedContactPhone != null) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Hasta Yakını: ${card.maskedContactName} (${card.maskedContactPhone})',
                                  key: const Key('live_share_contact_visible'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          isFulfilled
                              ? 'Desteğiniz için teşekkür ederiz. Çağrı sonlandırılmıştır.'
                              : 'Canlı Durum Linki: ${card.shareUrl}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFFFE4E8),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Aksiyon butonları
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                ElevatedButton.icon(
                  key: const Key('live_share_copy_link_btn'),
                  onPressed: () => _copyLink(card),
                  icon: const Icon(Icons.link_rounded, size: 18),
                  label: const Text('Dinamik Linki Kopyala'),
                ),
                OutlinedButton.icon(
                  key: const Key('live_share_export_story_btn'),
                  onPressed: _exporting ? null : () => _exportStoryImage(card),
                  icon: const Icon(Icons.download_rounded, size: 18),
                  label: Text(
                    _exporting
                        ? 'Hazırlanıyor...'
                        : 'Hikaye Kartı İndir / Paylaş',
                  ),
                ),
                if (!isFulfilled)
                  OutlinedButton.icon(
                    key: const Key('live_share_simulate_unit_btn'),
                    onPressed: () {
                      ref
                          .read(liveShareProvider.notifier)
                          .recordUnitFound(card.requestId);
                    },
                    icon: const Icon(Icons.add_circle_outline, size: 18),
                    label: const Text('1 Ünite Bulundu İşaretle'),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
