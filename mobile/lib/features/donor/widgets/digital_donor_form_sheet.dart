import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/qr_code_box.dart';
import '../../hemovigilance/services/certificate_exporter.dart';
import '../services/digital_donor_form_service.dart';

/// 3 Adımlı Dijital Donör Sorgulama Formu (QR / PDF).
Future<void> showDigitalDonorFormSheet(
  BuildContext context, {
  required String donorName,
  required String bloodGroup,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _DigitalDonorFormSheet(
      donorName: donorName,
      bloodGroup: bloodGroup,
    ),
  );
}

class _DigitalDonorFormSheet extends StatefulWidget {
  const _DigitalDonorFormSheet({
    required this.donorName,
    required this.bloodGroup,
  });

  final String donorName;
  final String bloodGroup;

  @override
  State<_DigitalDonorFormSheet> createState() => _DigitalDonorFormSheetState();
}

class _DigitalDonorFormSheetState extends State<_DigitalDonorFormSheet> {
  int _step = 0; // 0: Genel Sağlık, 1: Seyahat/Cerrahi, 2: QR & PDF
  bool _noFever = true;
  bool _noAntibiotics = true;
  bool _noSurgeryOrTravel = true;
  bool _kvkkAccepted = true;
  DigitalDonorFormSubmission? _submission;

  void _completeForm() {
    setState(() {
      _submission = DigitalDonorFormSubmission.create(
        rawDonorName: widget.donorName,
        bloodGroup: widget.bloodGroup,
        noFeverOrInfection: _noFever,
        noRecentAntibiotics: _noAntibiotics,
        noRecentSurgeryOrTravel: _noSurgeryOrTravel,
        kvkkConsentAccepted: _kvkkAccepted,
      );
      _step = 2;
    });
  }

  Future<void> _exportPdf() async {
    final sub = _submission;
    if (sub == null) return;
    final bytes = DigitalDonorFormPdfBuilder.buildBytes(sub);
    await Clipboard.setData(ClipboardData(text: sub.formId));
    final msg = await exportCertificatePdf(
      fileName: 'Donor-Sorgulama-${sub.formId}.pdf',
      bytes: bytes,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(msg),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sub = _submission;
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
                const Icon(Icons.assignment_turned_in_outlined,
                    color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Dijital Donör Sorgulama Formu (Adım ${_step + 1}/3)',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_step == 0) ...[
              SwitchListTile.adaptive(
                value: _noFever,
                onChanged: (v) => setState(() => _noFever = v),
                title: const Text('Son 48 saatte ateş veya enfeksiyon geçirmedim'),
              ),
              SwitchListTile.adaptive(
                value: _noAntibiotics,
                onChanged: (v) => setState(() => _noAntibiotics = v),
                title: const Text('Son 7 günde antibiyotik kullanmadım'),
              ),
              const SizedBox(height: 10),
              ElevatedButton(
                key: const Key('donor_form_next_1'),
                onPressed: () => setState(() => _step = 1),
                child: const Text('Devam Et (Adım 2/3)'),
              ),
            ] else if (_step == 1) ...[
              SwitchListTile.adaptive(
                value: _noSurgeryOrTravel,
                onChanged: (v) => setState(() => _noSurgeryOrTravel = v),
                title: const Text(
                    'Son 6 ayda cerrahi işlem veya riskli bölge seyahati olmadı'),
              ),
              SwitchListTile.adaptive(
                value: _kvkkAccepted,
                onChanged: (v) => setState(() => _kvkkAccepted = v),
                title: const Text(
                    'KVKK kapsamında dijital ön tarama beyanımı onaylıyorum'),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  TextButton(
                    onPressed: () => setState(() => _step = 0),
                    child: const Text('Geri'),
                  ),
                  const Spacer(),
                  ElevatedButton(
                    key: const Key('donor_form_submit_btn'),
                    onPressed: _completeForm,
                    child: const Text('QR & PDF Oluştur'),
                  ),
                ],
              ),
            ] else if (sub != null) ...[
              Center(
                child: QrCodeBox(
                  key: const Key('donor_form_qr_box'),
                  data: sub.qrPayload,
                  size: 132,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Form No: ${sub.formId} • KVKK: ${sub.maskedDonorName} (${sub.bloodGroup})',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
              ),
              const SizedBox(height: 4),
              Text(
                sub.isCleared
                    ? 'Durum: Ön Tarama Uygun — Kan merkezinde QR okutarak hızlı giriş yapabilirsiniz.'
                    : 'Durum: Hekim Değerlendirmesi Gerekli (Hassas yanıtlar maskelidir).',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppTheme.slateMuted,
                ),
              ),
              const SizedBox(height: 14),
              ElevatedButton.icon(
                key: const Key('donor_form_pdf_btn'),
                onPressed: _exportPdf,
                icon: const Icon(Icons.picture_as_pdf_outlined),
                label: const Text('Formu PDF Olarak İndir'),
              ),
            ],
          ],
        ),
      ),
    ),
    );
  }
}
