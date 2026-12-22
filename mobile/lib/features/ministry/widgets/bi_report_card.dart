import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/file_exporter.dart';
import '../services/bi_report_service.dart';

/// Hem Hastane Portalı hem Bakanlık Komuta Merkezi için ortak Kurumsal BI Rapor kartı.
class BiReportCard extends StatefulWidget {
  const BiReportCard({
    super.key,
    required this.institutionName,
    this.isMinistry = false,
  });

  final String institutionName;
  final bool isMinistry;

  @override
  State<BiReportCard> createState() => _BiReportCardState();
}

class _BiReportCardState extends State<BiReportCard> {
  BiReportPeriod _period = BiReportPeriod.monthly;
  bool _exporting = false;

  Future<void> _export({required bool isPdf}) async {
    setState(() => _exporting = true);
    try {
      final summary = BiReportService.generateSummary(
        institutionName: widget.institutionName,
        period: _period,
        isMinistry: widget.isMinistry,
      );
      final bytes = isPdf
          ? BiReportService.buildPdfBytes(summary)
          : BiReportService.buildCsvBytes(summary);
      final ext = isPdf ? 'pdf' : 'csv';
      final prefix = widget.isMinistry ? 'Bakanlik-BI' : 'Hastane-BI';
      final msg = await exportPlatformFile(
        fileName: '$prefix-${_period.name}.$ext',
        bytes: bytes,
        label: isPdf ? 'Resmi Antetli PDF Raporu' : 'Excel/CSV BI Raporu',
      );
      if (!isPdf) {
        await Clipboard.setData(
          ClipboardData(
            text:
                '${summary.institutionName} | ${summary.period.label} | Bağış: ${summary.totalDonations} | Karşılama: %${summary.fulfillmentRatePercent}',
          ),
        );
      }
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
    final summary = BiReportService.generateSummary(
      institutionName: widget.institutionName,
      period: _period,
      isMinistry: widget.isMinistry,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined, color: AppTheme.primaryRed),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Kurumsal BI Raporlama & Dışa Aktarım',
                    style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                  ),
                ),
                SegmentedButton<BiReportPeriod>(
                  segments: const [
                    ButtonSegment(
                      value: BiReportPeriod.monthly,
                      label: Text('Aylık'),
                    ),
                    ButtonSegment(
                      value: BiReportPeriod.yearly,
                      label: Text('Yıllık'),
                    ),
                  ],
                  selected: {_period},
                  onSelectionChanged: (s) =>
                      setState(() => _period = s.first),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _BiMetricChip(
                  label: 'Bağış Hacmi',
                  value: '${summary.totalDonations} ünite',
                ),
                _BiMetricChip(
                  label: 'Karşılama Oranı',
                  value: '%${summary.fulfillmentRatePercent.toStringAsFixed(1)}',
                ),
                _BiMetricChip(
                  label: 'İmha (Fire) Oranı',
                  value: '%${summary.wasteRatePercent.toStringAsFixed(1)}',
                ),
                _BiMetricChip(
                  label: 'Ort. Acil Yanıt',
                  value: '${summary.avgEmergencyResponseMinutes.toStringAsFixed(1)} dk',
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  key: Key(widget.isMinistry
                      ? 'ministry_export_pdf_btn'
                      : 'hospital_export_pdf_btn'),
                  onPressed: _exporting ? null : () => _export(isPdf: true),
                  icon: const Icon(Icons.picture_as_pdf_outlined, size: 18),
                  label: const Text('Resmi Antetli PDF'),
                ),
                OutlinedButton.icon(
                  key: Key(widget.isMinistry
                      ? 'ministry_export_csv_btn'
                      : 'hospital_export_csv_btn'),
                  onPressed: _exporting ? null : () => _export(isPdf: false),
                  icon: const Icon(Icons.table_chart_outlined, size: 18),
                  label: const Text('CSV / Excel Dışa Aktar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BiMetricChip extends StatelessWidget {
  const _BiMetricChip({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.backgroundLight,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.borderLight),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 11, color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13.5,
              color: AppTheme.darkNavy,
            ),
          ),
        ],
      ),
    );
  }
}
