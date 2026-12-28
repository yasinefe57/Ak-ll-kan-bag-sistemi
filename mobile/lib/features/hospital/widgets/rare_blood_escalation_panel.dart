import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../ministry/models/irdp_rare_network_models.dart';
import '../../ministry/services/irdp_rare_network_service.dart';

/// Hastane / Hekim Portalı — Bakanlığa Nadir Kan Eskalasyon Bildirimi.
///
/// Hekim bu ekrandan yalnızca ultra nadir kan grubu tespit ettiğinde Sağlık
/// Bakanlığına resmi eskalasyon bildirimi yapabilir ve ilettiği taleplerin
/// durumunu salt okunur (read-only) olarak izleyebilir. Uluslararası stok
/// sorgulama ve sınır ötesi IRDP talepleri yalnızca Bakanlık yetkisindedir.
class RareBloodEscalationPanel extends ConsumerStatefulWidget {
  const RareBloodEscalationPanel({
    super.key,
    required this.hospitalName,
    this.actorRole = 'hospital',
    this.actorName = 'Hematoloji Uzmanı',
  });

  final String hospitalName;
  final String actorRole;
  final String actorName;

  @override
  ConsumerState<RareBloodEscalationPanel> createState() =>
      _RareBloodEscalationPanelState();
}

class _RareBloodEscalationPanelState
    extends ConsumerState<RareBloodEscalationPanel> {
  final _formKey = GlobalKey<FormState>();
  final _caseCodeCtrl = TextEditingController(text: 'VAKA-2026-');
  final _justificationCtrl = TextEditingController();

  UltraRarePhenotype _selectedPhenotype = UltraRarePhenotype.bombayOh;
  RareBloodUrgency _selectedUrgency = RareBloodUrgency.critical;
  int _unitsNeeded = 2;

  @override
  void dispose() {
    _caseCodeCtrl.dispose();
    _justificationCtrl.dispose();
    super.dispose();
  }

  void _submitEscalation() {
    if (!_formKey.currentState!.validate()) return;
    try {
      final created = ref
          .read(irdpRareNetworkProvider.notifier)
          .submitRareBloodEscalation(
            phenotype: _selectedPhenotype,
            unitsNeeded: _unitsNeeded,
            urgency: _selectedUrgency,
            caseCode: _caseCodeCtrl.text.trim(),
            clinicalJustification: _justificationCtrl.text.trim(),
            hospitalName: widget.hospitalName,
            actorRole: widget.actorRole,
            actorName: widget.actorName,
          );
      _caseCodeCtrl.text = 'VAKA-2026-';
      _justificationCtrl.clear();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            'Bakanlığa nadir kan eskalasyon bildirimi iletildi (${created.id}).',
          ),
        ),
      );
    } on IrdpAuthorizationException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.primaryRedDark,
          content: Text(e.message),
        ),
      );
    }
  }

  Color _statusColor(RareBloodEscalationStatus status) {
    switch (status) {
      case RareBloodEscalationStatus.underMinistryReview:
        return AppTheme.warningAmber;
      case RareBloodEscalationStatus.scanningNationalStock:
        return const Color(0xFF1D4ED8);
      case RareBloodEscalationStatus.internationalProcessInitiated:
        return AppTheme.primaryRed;
      case RareBloodEscalationStatus.approvedAndDispatched:
        return AppTheme.successGreen;
    }
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} $h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final escalations = ref.watch(
      irdpRareNetworkProvider.select((s) => s.escalations),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card(
          key: const Key('rare_escalation_form_card'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: AppTheme.primaryRed.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.outbound_outlined,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Bakanlığa Nadir Kan Eskalasyon Bildirimi',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Ultra nadir fenotip tespitinde Sağlık Bakanlığına resmi bildirim gönderin. Ulusal stok taraması ve uluslararası süreç Bakanlık tarafından yürütülür.',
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
                  const Text(
                    'Nadir Fenotip Seçimi',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final phenotype in UltraRarePhenotype.values)
                        ChoiceChip(
                          key: Key('rare_escalation_phenotype_${phenotype.name}'),
                          label: Text(phenotype.label),
                          selected: _selectedPhenotype == phenotype,
                          selectedColor:
                              AppTheme.primaryRed.withValues(alpha: 0.14),
                          onSelected: (_) =>
                              setState(() => _selectedPhenotype = phenotype),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 12,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: [
                          const Text(
                            'Ünite:',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          IconButton(
                            key: const Key('rare_escalation_units_dec'),
                            onPressed: _unitsNeeded > 1
                                ? () => setState(() => _unitsNeeded--)
                                : null,
                            icon: const Icon(Icons.remove_circle_outline),
                          ),
                          Text(
                            '$_unitsNeeded Ünite',
                            key: const Key('rare_escalation_units_value'),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          IconButton(
                            key: const Key('rare_escalation_units_inc'),
                            onPressed: _unitsNeeded < 10
                                ? () => setState(() => _unitsNeeded++)
                                : null,
                            icon: const Icon(Icons.add_circle_outline),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final urgency in RareBloodUrgency.values)
                            ChoiceChip(
                              key: Key('rare_escalation_urgency_${urgency.name}'),
                              label: Text(urgency.label),
                              selected: _selectedUrgency == urgency,
                              selectedColor: urgency == RareBloodUrgency.critical
                                  ? AppTheme.primaryRed
                                  : AppTheme.darkNavy,
                              labelStyle: TextStyle(
                                color: _selectedUrgency == urgency
                                    ? Colors.white
                                    : AppTheme.darkNavy,
                                fontWeight: FontWeight.w700,
                              ),
                              onSelected: (_) =>
                                  setState(() => _selectedUrgency = urgency),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('rare_escalation_case_code_field'),
                    controller: _caseCodeCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Anonim Hasta / Vaka Kodu',
                      hintText: 'Örn. VAKA-2026-4910',
                      prefixIcon: Icon(Icons.badge_outlined),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.length < 6) {
                        return 'Geçerli bir anonim vaka kodu giriniz (en az 6 karakter).';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    key: const Key('rare_escalation_justification_field'),
                    controller: _justificationCtrl,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Kısa Klinik Gerekçe',
                      hintText:
                          'Örn. Acil cerrahi öncesi antikor taramasında ultra nadir fenotip doğrulandı.',
                      prefixIcon: Icon(Icons.medical_information_outlined),
                    ),
                    validator: (value) {
                      final trimmed = (value ?? '').trim();
                      if (trimmed.length < 10) {
                        return 'Lütfen en az 10 karakterlik kısa klinik gerekçe giriniz.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      key: const Key('rare_escalation_submit_btn'),
                      onPressed: _submitEscalation,
                      icon: const Icon(Icons.send_outlined, size: 18),
                      label: const Text('Bakanlığa Eskalasyon Bildirimi Gönder'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Gönderilen Eskalasyon Talepleri (Salt Okunur Takip)',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
              ),
            ),
            Text(
              '${escalations.length} Kayıt',
              style: const TextStyle(
                fontSize: 12,
                color: AppTheme.slateMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        if (escalations.isEmpty)
          const Card(
            key: Key('rare_escalation_empty_card'),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Henüz Bakanlığa iletilmiş nadir kan eskalasyon bildirimi yok.',
                style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
              ),
            ),
          )
        else
          for (final esc in escalations)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Card(
                key: Key('hospital_escalation_card_${esc.id}'),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${esc.id} • ${esc.phenotype.label}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Container(
                            key: Key('hospital_escalation_status_${esc.id}'),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: _statusColor(esc.status)
                                  .withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              esc.status.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: _statusColor(esc.status),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Vaka: ${esc.caseCode} • ${esc.unitsNeeded} Ünite • ${esc.urgency.label} • ${_formatTime(esc.updatedAt)}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        esc.clinicalJustification,
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      if (esc.linkedIrdpCode != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          'Bakanlık Referans Kodu: ${esc.linkedIrdpCode}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      _ReadOnlyEscalationStepper(currentStatus: esc.status),
                    ],
                  ),
                ),
              ),
            ),
      ],
    );
  }
}

class _ReadOnlyEscalationStepper extends StatelessWidget {
  const _ReadOnlyEscalationStepper({required this.currentStatus});

  final RareBloodEscalationStatus currentStatus;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final step in RareBloodEscalationStatus.values)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: step.stepIndex <= currentStatus.stepIndex
                  ? AppTheme.primaryRed.withValues(alpha: 0.12)
                  : AppTheme.backgroundLight,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: step.stepIndex == currentStatus.stepIndex
                    ? AppTheme.primaryRed
                    : AppTheme.borderLight,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  step.stepIndex < currentStatus.stepIndex
                      ? Icons.check_circle
                      : step.stepIndex == currentStatus.stepIndex
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                  size: 13,
                  color: step.stepIndex <= currentStatus.stepIndex
                      ? AppTheme.primaryRed
                      : AppTheme.slateMuted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    step.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: step.stepIndex == currentStatus.stepIndex
                          ? FontWeight.w800
                          : FontWeight.w600,
                      color: step.stepIndex <= currentStatus.stepIndex
                          ? AppTheme.darkNavy
                          : AppTheme.slateMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
