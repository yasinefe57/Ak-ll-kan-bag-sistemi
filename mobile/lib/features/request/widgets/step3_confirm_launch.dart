import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../providers/emergency_request_provider.dart';

/// Adım 3: Özet onay ve acil çağrıyı başlatma adımı.
class Step3ConfirmLaunch extends ConsumerStatefulWidget {
  const Step3ConfirmLaunch({super.key});

  @override
  ConsumerState<Step3ConfirmLaunch> createState() => _Step3ConfirmLaunchState();
}

class _Step3ConfirmLaunchState extends ConsumerState<Step3ConfirmLaunch> {
  late final TextEditingController _notesController;

  @override
  void initState() {
    super.initState();
    _notesController = TextEditingController(
      text: ref.read(emergencyRequestWizardProvider).notes,
    );
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bloodGroup = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.bloodGroup),
    );
    final urgency = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.urgency),
    );
    final unitsNeeded = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.unitsNeeded),
    );
    final hospitalName = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.hospitalName),
    );
    final approximateArea = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.approximateArea),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'Acil Çağrıyı Onayla',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Bilgileri kontrol ettikten sonra aşağıdaki butonla yakın uyumlu bağışçılara bildirim başlatabilirsiniz.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Column(
              children: [
                _SummaryRow(
                  icon: Icons.bloodtype,
                  label: 'Aranan Kan Grubu',
                  value: '$bloodGroup ($unitsNeeded Ünite)',
                  highlight: true,
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.priority_high_rounded,
                  label: 'Aciliyet Seviyesi',
                  value: urgency.label,
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.local_hospital_outlined,
                  label: 'Hastane / Merkez',
                  value: hospitalName,
                ),
                const Divider(height: AppSpacing.lg),
                _SummaryRow(
                  icon: Icons.location_on_outlined,
                  label: 'Yaklaşık Bölge',
                  value: approximateArea,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _notesController,
          maxLines: 3,
          onChanged: (value) =>
              ref.read(emergencyRequestWizardProvider.notifier).setNotes(value),
          decoration: const InputDecoration(
            labelText: 'Ek Not (İsteğe Bağlı)',
            hintText: 'Örn. Acil servis girişindeki kan bankasına başvurulabilir.',
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppTheme.darkNavy.withOpacity(0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.borderLight),
          ),
          child: const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.shield_outlined, color: AppTheme.darkNavy, size: 20),
              SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'KVKK Güvencesi: Acil çağrıda yalnızca hastane/kan merkezi ve yaklaşık bölge bilgisi yayınlanır. İletişim bilgileri yalnızca bağışçı onayından sonra paylaşılır.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: AppTheme.darkNavy,
                    height: 1.4,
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

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          color: highlight ? AppTheme.primaryRed : AppTheme.darkNavy,
          size: 22,
        ),
        const SizedBox(width: AppSpacing.sm + 4),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: highlight ? AppTheme.primaryRed : AppTheme.darkNavy,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
