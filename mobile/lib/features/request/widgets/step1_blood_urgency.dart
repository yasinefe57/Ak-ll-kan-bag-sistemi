import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/blood_request_model.dart';
import '../providers/emergency_request_provider.dart';

/// Adım 1: Kan grubu, aciliyet seviyesi ve ünite sayısı seçimi.
class Step1BloodUrgency extends ConsumerWidget {
  const Step1BloodUrgency({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedGroup = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.bloodGroup),
    );
    final selectedUrgency = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.urgency),
    );
    final unitsNeeded = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.unitsNeeded),
    );
    final notifier = ref.read(emergencyRequestWizardProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'Hangi kan grubuna ihtiyaç var?',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Gerekli kan grubunu ve aciliyet düzeyini seçerek bir sonraki adıma geçin.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        LayoutBuilder(
          builder: (context, constraints) {
            final crossAxisCount = constraints.maxWidth >= 520 ? 8 : 4;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: kBloodGroups.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                mainAxisSpacing: AppSpacing.sm,
                crossAxisSpacing: AppSpacing.sm,
                childAspectRatio: 1.25,
              ),
              itemBuilder: (context, index) {
                final group = kBloodGroups[index];
                final isSelected = group == selectedGroup;

                return Semantics(
                  button: true,
                  selected: isSelected,
                  label: 'Kan grubu $group',
                  child: InkWell(
                    onTap: () => notifier.selectBloodGroup(group),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      constraints: const BoxConstraints(
                        minWidth: AppSpacing.minTouchTarget,
                        minHeight: AppSpacing.minTouchTarget,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.primaryRed
                            : AppTheme.surfaceWhite,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.primaryRed
                              : AppTheme.borderLight,
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          group,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : AppTheme.darkNavy,
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Aciliyet Seviyesi',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        ...RequestUrgency.values.map((urgency) {
          final isSelected = urgency == selectedUrgency;
          final accentColor = switch (urgency) {
            RequestUrgency.critical => AppTheme.primaryRed,
            RequestUrgency.urgent => AppTheme.warningAmber,
            RequestUrgency.normal => AppTheme.darkNavy,
          };

          return Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: isSelected ? accentColor : AppTheme.borderLight,
                  width: isSelected ? 2 : 1,
                ),
              ),
              child: InkWell(
                onTap: () => notifier.selectUrgency(urgency),
                borderRadius: BorderRadius.circular(14),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    child: Row(
                      children: [
                        Icon(
                          isSelected
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                          color: accentColor,
                        ),
                        const SizedBox(width: AppSpacing.sm + 4),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                urgency.label,
                                style: TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                  color: accentColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                urgency.description,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: AppSpacing.md),
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'İhtiyaç Duyulan Ünite',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '1 ile 10 ünite arasında seçebilirsiniz.',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Ünite azalt',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  onPressed: unitsNeeded > 1
                      ? () => notifier.setUnitsNeeded(unitsNeeded - 1)
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Text(
                  '$unitsNeeded',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.darkNavy,
                  ),
                ),
                IconButton(
                  tooltip: 'Ünite artır',
                  constraints: const BoxConstraints(
                    minWidth: AppSpacing.minTouchTarget,
                    minHeight: AppSpacing.minTouchTarget,
                  ),
                  onPressed: unitsNeeded < 10
                      ? () => notifier.setUnitsNeeded(unitsNeeded + 1)
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
