import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../ministry/providers/system_health_provider.dart';
import '../models/medical_eligibility.dart';
import '../providers/eligibility_provider.dart';

/// Bağış yapmadan veya acil çağrıyı kabul etmeden önce zorunlu
/// Tıbbi Uygunluk ve Sağlık Taraması alt sayfasını açar.
/// Kullanıcı tıbben uygunsa `true`, tıbbi engel veya erteleme varsa `false` döner.
Future<bool> showPreDonationScreeningSheet(
  BuildContext context,
  WidgetRef ref, {
  String actionTitle = 'Kan Bağışı Öncesi Tıbbi Tarama',
  String confirmLabel = 'Uygunluğumu Onayla ve Devam Et',
}) async {
  final approved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _PreDonationScreeningSheet(
      actionTitle: actionTitle,
      confirmLabel: confirmLabel,
    ),
  );
  return approved == true;
}

class _PreDonationScreeningSheet extends ConsumerStatefulWidget {
  const _PreDonationScreeningSheet({
    required this.actionTitle,
    required this.confirmLabel,
  });

  final String actionTitle;
  final String confirmLabel;

  @override
  ConsumerState<_PreDonationScreeningSheet> createState() =>
      _PreDonationScreeningSheetState();
}

class _PreDonationScreeningSheetState
    extends ConsumerState<_PreDonationScreeningSheet> {
  late Set<String> _selectedChronic;
  late Set<String> _selectedTemporary;
  late TextEditingController _ageCtrl;
  late TextEditingController _weightCtrl;
  bool _honestyDeclared = false;
  String? _validationError;

  @override
  void initState() {
    super.initState();
    final current = ref.read(medicalEligibilityProvider);
    _selectedChronic = Set<String>.from(current.chronicConditionIds);
    _selectedTemporary = Set<String>.from(current.temporaryConditionIds);
    _ageCtrl = TextEditingController(
      text: current.age != null ? '${current.age}' : '',
    );
    _weightCtrl = TextEditingController(
      text: current.weightKg != null ? current.weightKg!.toStringAsFixed(0) : '',
    );
  }

  @override
  void dispose() {
    _ageCtrl.dispose();
    _weightCtrl.dispose();
    super.dispose();
  }

  MedicalScreeningProfile _buildDraftProfile() {
    final current = ref.read(medicalEligibilityProvider);
    return current.copyWith(
      age: int.tryParse(_ageCtrl.text.trim()),
      weightKg: double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.')),
      chronicConditionIds: _selectedChronic,
      temporaryConditionIds: _selectedTemporary,
      isScreened: true,
    );
  }

  void _evaluateAndSubmit() {
    final age = int.tryParse(_ageCtrl.text.trim());
    final weight = double.tryParse(_weightCtrl.text.trim().replaceAll(',', '.'));

    if (age == null || age < 1 || age > 120) {
      setState(() => _validationError = 'Lütfen geçerli yaşınızı giriniz.');
      return;
    }
    if (weight == null || weight < 20 || weight > 250) {
      setState(() => _validationError = 'Lütfen geçerli kilonuzu (kg) giriniz.');
      return;
    }

    final draft = _buildDraftProfile();
    final result = draft.evaluate();

    // Kullanıcının tıbbi tarama kaydını sakla
    ref.read(medicalEligibilityProvider.notifier).updatePreDonationScreening(
          age: age,
          weightKg: weight,
          chronicConditionIds: _selectedChronic,
          temporaryConditionIds: _selectedTemporary,
        );

    if (!result.canDonate) {
      setState(() {
        _validationError = null;
      });
      return;
    }

    if (!_honestyDeclared) {
      setState(() {
        _validationError =
            'Devam etmek için tıbbi beyan doğruluğunu onaylamalısınız.';
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final draft = _buildDraftProfile();
    final result = draft.evaluate();
    final enabizOutage = ref.watch(isEnabizOutageProvider);
    final maxHeight = MediaQuery.sizeOf(context).height * 0.9;

    return Container(
      constraints: BoxConstraints(maxHeight: maxHeight),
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
                    Icons.medical_services_outlined,
                    color: AppTheme.primaryRed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.actionTitle,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.darkNavy,
                        ),
                      ),
                      const Text(
                        'Ulusal Kan Bağışı Güvenlik Kriterleri Kontrolü',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.slateMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Kapat',
                  onPressed: () => Navigator.of(context).pop(false),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
          ),
          if (enabizOutage)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Container(
                key: const Key('enabiz_outage_manual_screening_banner'),
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppTheme.warningAmber),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.warning_amber_rounded,
                      size: 18,
                      color: Color(0xFFB45309),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'e-Nabız tıbbi geçmişi çekilemiyor — Manuel tarama anketi zorunlu',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF92400E),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const Divider(height: 1),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const Key('screening_age_field'),
                          controller: _ageCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Yaşınız',
                            hintText: '18 - 65',
                            prefixIcon: Icon(Icons.cake_outlined, size: 20),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          key: const Key('screening_weight_field'),
                          controller: _weightCtrl,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            labelText: 'Kilonuz (kg)',
                            hintText: 'En az 50 kg',
                            prefixIcon:
                                Icon(Icons.monitor_weight_outlined, size: 20),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    '1. Kronik veya Bulaşıcı Hastalık Öyküsü',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Aşağıdakilerden herhangi biri sizde varsa lütfen işaretleyin:',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                  ),
                  const SizedBox(height: 8),
                  for (final cond in kChronicConditions)
                    _ConditionTile(
                      condition: cond,
                      selected: _selectedChronic.contains(cond.id),
                      onChanged: (checked) => setState(() {
                        if (checked) {
                          _selectedChronic.add(cond.id);
                        } else {
                          _selectedChronic.remove(cond.id);
                        }
                      }),
                    ),
                  const SizedBox(height: 16),
                  const Text(
                    '2. Bağış Öncesi Güncel Sağlık Durumu',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Son dönemdeki durumunuzla eşleşen maddeleri işaretleyin:',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                  ),
                  const SizedBox(height: 8),
                  for (final cond in kPreDonationChecks)
                    _ConditionTile(
                      condition: cond,
                      selected: _selectedTemporary.contains(cond.id),
                      onChanged: (checked) => setState(() {
                        if (checked) {
                          _selectedTemporary.add(cond.id);
                        } else {
                          _selectedTemporary.remove(cond.id);
                        }
                      }),
                    ),
                  const SizedBox(height: 14),
                  if (!result.canDonate) _IneligibleResultCard(result: result),
                  if (result.canDonate) ...[
                    Material(
                      color: const Color(0xFFECFDF3),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                        side: const BorderSide(color: Color(0xFFBBF7D0)),
                      ),
                      child: CheckboxListTile(
                        key: const Key('screening_honesty_checkbox'),
                        value: _honestyDeclared,
                        activeColor: AppTheme.successGreen,
                        controlAffinity: ListTileControlAffinity.leading,
                        title: const Text(
                          'Yukarıdaki sağlık bilgilerimin doğru olduğunu, kronik veya bulaşıcı bir kan hastalığım bulunmadığını beyan ederim.',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        onChanged: (v) => setState(() {
                          _honestyDeclared = v ?? false;
                          if (_honestyDeclared) _validationError = null;
                        }),
                      ),
                    ),
                  ],
                  if (_validationError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _validationError!,
                      style: const TextStyle(
                        color: AppTheme.primaryRedDark,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppTheme.borderLight)),
            ),
            child: result.canDonate
                ? ElevatedButton.icon(
                    key: const Key('screening_confirm_button'),
                    onPressed: _evaluateAndSubmit,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                    ),
                    icon: const Icon(Icons.verified_outlined),
                    label: Text(widget.confirmLabel),
                  )
                : OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).pop(false),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 52),
                      foregroundColor: AppTheme.primaryRedDark,
                      side: const BorderSide(color: AppTheme.primaryRedDark),
                    ),
                    icon: const Icon(Icons.block),
                    label: const Text('Tıbbi Engel Nedeniyle Bağış Yapılamaz'),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ConditionTile extends StatelessWidget {
  const _ConditionTile({
    required this.condition,
    required this.selected,
    required this.onChanged,
  });

  final MedicalConditionOption condition;
  final bool selected;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: selected ? const Color(0xFFFDECEE) : const Color(0xFFFAF8FB),
        borderRadius: BorderRadius.circular(12),
        child: CheckboxListTile(
          value: selected,
          dense: true,
          activeColor: AppTheme.primaryRed,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? AppTheme.primaryRed : AppTheme.borderLight,
            ),
          ),
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(
            condition.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
              color: AppTheme.darkNavy,
            ),
          ),
          subtitle: Text(
            condition.detail,
            style: const TextStyle(fontSize: 11.5, color: AppTheme.slateMuted),
          ),
          onChanged: (v) => onChanged(v ?? false),
        ),
      ),
    );
  }
}

class _IneligibleResultCard extends StatelessWidget {
  const _IneligibleResultCard({required this.result});

  final MedicalEligibilityResult result;

  @override
  Widget build(BuildContext context) {
    final isPermanent =
        result.status == MedicalEligibilityStatus.permanentIneligible;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isPermanent ? const Color(0xFFFDECEE) : const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              isPermanent ? const Color(0xFFF5B7BF) : const Color(0xFFFED7AA),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isPermanent ? Icons.gpp_bad_outlined : Icons.schedule_rounded,
                color: isPermanent
                    ? AppTheme.primaryRedDark
                    : AppTheme.warningAmber,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  result.status.label,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 14.5,
                    color: isPermanent
                        ? AppTheme.primaryRedDark
                        : AppTheme.warningAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final reason in result.reasons)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                '• $reason',
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppTheme.darkNavy,
                  height: 1.35,
                ),
              ),
            ),
          const SizedBox(height: 6),
          const Text(
            'Hasta ve bağışçı güvenliği gereği şu an kan bağışı onayı verilememektedir.',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppTheme.slateMuted,
            ),
          ),
        ],
      ),
    );
  }
}
