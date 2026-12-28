import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../hemovigilance/services/certificate_exporter.dart';
import '../services/hemovigilance_reaction_service.dart';

/// Tek tıkla açılan Sağlık Bakanlığı Ulusal Hemovijilans Rehberi formatında
/// Transfüzyon Reaksiyon Bildirim Formu ve PDF çıktısı.
Future<void> showTransfusionReactionSheet(
  BuildContext context,
  WidgetRef ref, {
  required String hospitalName,
  String? initialPatientName,
  String? initialProtocolNo,
  String? initialUnitCode,
  String? initialBloodGroup,
  void Function(TransfusionReactionReport report)? onReactionRecorded,
}) async {
  final formKey = GlobalKey<FormState>();
  final patientCtrl =
      TextEditingController(text: initialPatientName ?? 'Ahmet Yılmaz');
  final protocolCtrl =
      TextEditingController(text: initialProtocolNo ?? 'PRT-2026-8841');
  final unitCtrl =
      TextEditingController(text: initialUnitCode ?? '=G123426004812');
  final actionCtrl = TextEditingController(
    text: 'Transfüzyon derhal durduruldu, damar yolu %0.9 NaCl ile açık tutuldu, numuneler laboratuvara gönderildi.',
  );

  var selectedGroup = initialBloodGroup ?? 'A+';
  var reactionType = TransfusionReactionType.febrileNonHemolytic;
  var severity = ReactionSeverity.moderate;
  TransfusionReactionReport? generatedReport;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModalState) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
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
                    const Row(
                      children: [
                        Icon(
                          Icons.assignment_late_outlined,
                          color: AppTheme.primaryRed,
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Ulusal Hemovijilans Reaksiyon Bildirimi',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'T.C. Sağlık Bakanlığı Ulusal Hemovijilans Rehberi formatında resmi bildirim & PDF.',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (generatedReport == null) ...[
                      TextFormField(
                        key: const Key('reaction_patient_field'),
                        controller: patientCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Hasta Ad Soyad (PDF\'de KVKK Maskelenir)',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            (v ?? '').trim().length < 3 ? 'Zorunlu alan' : null,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              key: const Key('reaction_protocol_field'),
                              controller: protocolCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Protokol No',
                              ),
                              validator: (v) => (v ?? '').trim().length < 4
                                  ? 'Geçersiz protokol'
                                  : null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextFormField(
                              key: const Key('reaction_unit_field'),
                              controller: unitCtrl,
                              decoration: const InputDecoration(
                                labelText: 'ISBT 128 Ünite No',
                              ),
                              validator: (v) => (v ?? '').trim().length < 5
                                  ? 'Geçersiz barkod'
                                  : null,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<TransfusionReactionType>(
                        key: const Key('reaction_type_dropdown'),
                        value: reactionType,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Reaksiyon Tipi',
                        ),
                        items: [
                          for (final t in TransfusionReactionType.values)
                            DropdownMenuItem(
                              value: t,
                              child: Text(t.label, overflow: TextOverflow.ellipsis),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setModalState(() => reactionType = v);
                        },
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            flex: 2,
                            child: DropdownButtonFormField<ReactionSeverity>(
                              value: severity,
                              isExpanded: true,
                              decoration: const InputDecoration(
                                labelText: 'Şiddet Derecesi',
                              ),
                              items: [
                                for (final s in ReactionSeverity.values)
                                  DropdownMenuItem(
                                    value: s,
                                    child: Text(
                                      s.label,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => severity = v);
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              value: selectedGroup,
                              decoration: const InputDecoration(
                                labelText: 'Grup',
                              ),
                              items: const [
                                '0-',
                                '0+',
                                'A-',
                                'A+',
                                'B-',
                                'B+',
                                'AB-',
                                'AB+',
                              ]
                                  .map(
                                    (g) => DropdownMenuItem(
                                      value: g,
                                      child: Text(g),
                                    ),
                                  )
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) {
                                  setModalState(() => selectedGroup = v);
                                }
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextFormField(
                        controller: actionCtrl,
                        maxLines: 2,
                        decoration: const InputDecoration(
                          labelText: 'Alınan Klinik Aksiyon',
                        ),
                        validator: (v) => (v ?? '').trim().length < 8
                            ? 'Klinik aksiyon giriniz'
                            : null,
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        key: const Key('reaction_submit_btn'),
                        onPressed: () {
                          if (!formKey.currentState!.validate()) return;
                          final report = TransfusionReactionReport.create(
                            hospitalName: hospitalName,
                            patientFullName: patientCtrl.text,
                            protocolNo: protocolCtrl.text,
                            isbtUnitCode: unitCtrl.text,
                            bloodGroup: selectedGroup,
                            reactionType: reactionType,
                            severity: severity,
                            clinicalAction: actionCtrl.text,
                          );
                          ref.read(auditLogProvider.notifier).record(
                                action: AuditAction.hemovigilanceReactionReported,
                                actorName: 'Hastane Hekimi',
                                actorRole: 'hospital',
                                targetId: report.reportCode,
                                detail:
                                    '${report.reactionType.label} (${report.severity.label})',
                              );
                          onReactionRecorded?.call(report);
                          setModalState(() => generatedReport = report);
                        },
                        icon: const Icon(Icons.verified_outlined),
                        label: const Text('Resmi Bildirimi Kaydet & PDF Hazırla'),
                      ),
                    ] else ...[
                      Container(
                        key: const Key('reaction_report_success_box'),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.successGreen.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.successGreen.withOpacity(0.35),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Resmi Bildirim Kaydedildi: ${generatedReport!.reportCode}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: AppTheme.successGreen,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Hasta (KVKK): ${generatedReport!.patientMaskedName} • Protokol: ${generatedReport!.protocolNo}',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                            Text(
                              '${generatedReport!.reactionType.label} (${generatedReport!.severity.label})',
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        key: const Key('reaction_download_pdf_btn'),
                        onPressed: () async {
                          final bytes = HemovigilanceReactionPdfBuilder.buildBytes(
                            generatedReport!,
                          );
                          final exportMsg = await exportCertificatePdf(
                            bytes: bytes,
                            fileName: '${generatedReport!.reportCode}.pdf',
                          );
                          if (ctx.mounted) {
                            ScaffoldMessenger.of(ctx).showSnackBar(
                              SnackBar(
                                backgroundColor: AppTheme.successGreen,
                                content: Text(exportMsg),
                              ),
                            );
                          }
                        },
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Ulusal Hemovijilans PDF İndir'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
