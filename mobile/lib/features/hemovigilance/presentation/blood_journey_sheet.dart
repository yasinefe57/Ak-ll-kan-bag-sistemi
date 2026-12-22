import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/qr_code_box.dart';
import '../../donor/models/donor_models.dart';
import '../models/hemovigilance_models.dart';
import '../services/certificate_exporter.dart';
import '../services/certificate_pdf_builder.dart';
import '../services/hemovigilance_ledger_service.dart';

/// Donörün bağış geçmişine tıkladığında açılan:
/// 1) "Kanım Nerede?" 5 Aşamalı Canlı Hemovijilans Zaman Çizelgesi
/// 2) Doğrulanabilir QR Kodlu "Hayat Kurtaran Sertifikası" & PDF Dışa Aktarım
Future<void> showBloodJourneySheet(
  BuildContext context, {
  required DonationHistoryItem donation,
  required String donorName,
}) {
  final record = BloodJourneyRecord.fromDonation(
    donation,
    donorName: donorName,
  );
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _BloodJourneySheet(record: record),
  );
}

class _BloodJourneySheet extends StatefulWidget {
  const _BloodJourneySheet({required this.record});

  final BloodJourneyRecord record;

  @override
  State<_BloodJourneySheet> createState() => _BloodJourneySheetState();
}

class _BloodJourneySheetState extends State<_BloodJourneySheet> {
  int _tab = 0; // 0: Kanım Nerede?, 1: Hayat Kurtaran Sertifikası, 2: SHA-256 Zincir
  bool _exporting = false;
  LedgerVerificationResult? _ledgerResult;

  String _formatDateTime(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} '
      '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  Future<void> _exportPdf() async {
    setState(() => _exporting = true);
    try {
      final bytes = CertificatePdfBuilder.buildBytes(widget.record);
      await Clipboard.setData(
        ClipboardData(text: widget.record.verificationCode),
      );
      final msg = await exportCertificatePdf(
        fileName: 'Hayat-Kurtaran-${widget.record.verificationCode}.pdf',
        bytes: bytes,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(msg),
        ),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final maxH = MediaQuery.sizeOf(context).height * 0.9;
    return Container(
      constraints: BoxConstraints(maxHeight: maxH),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceWhite,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: const Color(0xFFD6CDD4),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 12, 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFDECEE),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.timeline_rounded,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Hemovijilans — Kanım Nerede?',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${widget.record.unitBarcode} • ${widget.record.bloodGroup}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    key: const Key('hvj_tab_timeline'),
                    label: const Center(child: Text('5 Aşamalı Takip')),
                    selected: _tab == 0,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: _tab == 0 ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _tab = 0),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    key: const Key('hvj_tab_certificate'),
                    label: const Center(child: Text('QR Sertifika')),
                    selected: _tab == 1,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: _tab == 1 ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _tab = 1),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ChoiceChip(
                    key: const Key('hvj_tab_ledger'),
                    label: const Center(child: Text('SHA-256 Zincir')),
                    selected: _tab == 2,
                    selectedColor: AppTheme.primaryRed,
                    labelStyle: TextStyle(
                      color: _tab == 2 ? Colors.white : AppTheme.darkNavy,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) => setState(() => _tab = 2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: _tab == 0
                  ? _buildTimeline()
                  : _tab == 1
                      ? _buildCertificate()
                      : _buildLedger(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLedger() {
    final chain = HemovigilanceLedgerService.buildChain(widget.record);
    final result = _ledgerResult;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Değiştirilemez SHA-256 Hemovijilans Zinciri',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 4),
        const Text(
          'Her yaşam döngüsü adımı bir önceki bloğun SHA-256 özetiyle kriptografik olarak zincirlenir.',
          style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
        ),
        const SizedBox(height: 12),
        for (final b in chain)
          Container(
            key: Key('ledger_block_${b.index}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF9F6F8),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE6DDE2)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Blok #${b.index} • ${b.stageTitle}',
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Zaman: ${_formatDateTime(b.timestamp)}',
                  style: const TextStyle(
                    fontSize: 11,
                    color: AppTheme.slateMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Hash: ${b.hash.substring(0, 24)}...',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 11,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          key: const Key('ledger_verify_btn'),
          onPressed: () {
            setState(() {
              _ledgerResult = HemovigilanceLedgerService.verifyChain(chain);
            });
          },
          icon: const Icon(Icons.verified_outlined),
          label: const Text('Zincir Bütünlüğünü Doğrula'),
        ),
        if (result != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('ledger_verify_result'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: result.isValid
                  ? const Color(0xFFECFDF5)
                  : const Color(0xFFFEF2F2),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: result.isValid
                    ? AppTheme.successGreen
                    : AppTheme.primaryRedDark,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  result.isValid ? Icons.verified : Icons.error_outline,
                  color: result.isValid
                      ? AppTheme.successGreen
                      : AppTheme.primaryRedDark,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    result.message,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: result.isValid
                          ? const Color(0xFF065F46)
                          : AppTheme.primaryRedDark,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTimeline() {
    final r = widget.record;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < r.stages.length; i++)
          _TimelineStepTile(
            stage: r.stages[i],
            isLast: i == r.stages.length - 1,
            timeText: r.stages[i].completedAt != null
                ? _formatDateTime(r.stages[i].completedAt!)
                : 'İşlem bekleniyor',
          ),
        const SizedBox(height: 12),
        if (r.reachedPatient)
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.volunteer_activism,
                  color: AppTheme.successGreen,
                  size: 26,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Anonim Hasta Teşekkür Bildirimi',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: AppTheme.successGreen,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        r.anonymousThankYouMessage,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppTheme.darkNavy,
                          height: 1.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildCertificate() {
    final r = widget.record;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
            ),
            borderRadius: BorderRadius.circular(20),
            boxShadow: const [
              BoxShadow(
                color: Color(0x283D0A14),
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.workspace_premium,
                      color: Color(0xFFFFD166), size: 28),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'HAYAT KURTARAN SERTİFİKASI',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          r.donorName,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Kan Grubu: ${r.bloodGroup}',
                          style: const TextStyle(
                            color: Color(0xFFFFB8C2),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          r.hospitalName,
                          style: const TextStyle(
                            color: Color(0xFFEAD4D9),
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Doğrulama: ${r.verificationCode}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  QrCodeBox(
                    key: const Key('hvj_certificate_qr'),
                    data: r.qrPayload,
                    size: 104,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  for (final comp in r.components)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x22FFFFFF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        comp,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          key: const Key('hvj_export_pdf_button'),
          onPressed: _exporting ? null : _exportPdf,
          style: ElevatedButton.styleFrom(
            minimumSize: const Size(double.infinity, 52),
          ),
          icon: _exporting
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.picture_as_pdf_outlined),
          label: const Text('PDF Sertifikayı Dışa Aktar'),
        ),
      ],
    );
  }
}

class _TimelineStepTile extends StatelessWidget {
  const _TimelineStepTile({
    required this.stage,
    required this.isLast,
    required this.timeText,
  });

  final HemovigilanceStage stage;
  final bool isLast;
  final String timeText;

  @override
  Widget build(BuildContext context) {
    final activeColor = stage.isCompleted
        ? AppTheme.successGreen
        : const Color(0xFFD6CDD4);

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 30,
            child: Column(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: activeColor,
                  child: Icon(
                    stage.isCompleted ? Icons.check : Icons.schedule,
                    size: 15,
                    color: Colors.white,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2.5,
                      color: activeColor.withOpacity(0.5),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: stage.isCompleted
                      ? const Color(0xFFFAF8FB)
                      : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: stage.isCurrent
                        ? AppTheme.primaryRed
                        : AppTheme.borderLight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${stage.stepNumber}. ${stage.title}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: activeColor.withOpacity(0.14),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            stage.badgeText,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: stage.isCompleted
                                  ? AppTheme.successGreen
                                  : AppTheme.slateMuted,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      stage.subtitle,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      timeText,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
