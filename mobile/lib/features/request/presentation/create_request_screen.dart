import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../data/request_models.dart';
import 'request_provider.dart';

class CreateRequestScreen extends ConsumerWidget {
  const CreateRequestScreen({super.key});

  static const List<String> _bloodTypes = [
    'A+',
    'A-',
    'B+',
    'B-',
    'AB+',
    'AB-',
    '0+',
    '0-',
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(bloodRequestProvider);
    final notifier = ref.read(bloodRequestProvider.notifier);

    if (state.result != null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Acil Kan Talebi')),
        body: Padding(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: AppColors.success,
                  size: 64,
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  'Acil Çağrı Başlatıldı',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: AppColors.secondary,
                      ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  state.result!.message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: notifier.reset,
                    child: const Text('Yeni Talep Oluştur'),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Acil Kan Talebi (${state.currentStep + 1}/3)'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            _StepHeader(currentStep: state.currentStep),
            if (state.errorMessage != null)
              Container(
                width: double.infinity,
                color: AppColors.warning.withValues(alpha: 0.14),
                padding: const EdgeInsets.all(AppSpacing.sm),
                child: Text(
                  state.errorMessage!,
                  style: const TextStyle(color: AppColors.secondary),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: switch (state.currentStep) {
                  0 => _StepOneBloodAndUrgency(
                      bloodTypes: _bloodTypes,
                      selectedBloodType: state.selectedBloodType,
                      selectedUrgency: state.selectedUrgency,
                      onSelectBloodType: notifier.selectBloodType,
                      onSelectUrgency: notifier.selectUrgency,
                    ),
                  1 => _StepTwoLocationConfirm(
                      latitude: state.latitude,
                      longitude: state.longitude,
                      locationLabel: state.locationLabel,
                      isLocating: state.isLocating,
                      onUseGps: notifier.useCurrentGpsLocation,
                      onMapTap: notifier.setManualLocation,
                    ),
                  _ => _StepThreeConfirmation(state: state),
                },
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacing.md),
              child: Row(
                children: [
                  if (state.currentStep > 0) ...[
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: OutlinedButton(
                          onPressed:
                              state.isSubmitting ? null : notifier.previousStep,
                          child: const Text('Geri'),
                        ),
                      ),
                    ),
                    const SizedBox(width: AppSpacing.md),
                  ],
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: state.isSubmitting
                            ? null
                            : state.currentStep < 2
                                ? notifier.nextStep
                                : notifier.submitRequest,
                        child: state.isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                state.currentStep < 2
                                    ? 'Devam Et'
                                    : 'Acil Çağrıyı Başlat',
                              ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepHeader extends StatelessWidget {
  const _StepHeader({required this.currentStep});

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    const titles = ['1. Kan & Aciliyet', '2. Konum', '3. Onay'];
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: List.generate(titles.length, (index) {
          final isActive = index <= currentStep;
          return Expanded(
            child: Container(
              margin: EdgeInsets.only(right: index < 2 ? AppSpacing.xs : 0),
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              decoration: BoxDecoration(
                color: isActive
                    ? AppColors.primary.withValues(alpha: 0.12)
                    : AppColors.surface,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isActive ? AppColors.primary : AppColors.border,
                ),
              ),
              child: Text(
                titles[index],
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: isActive ? AppColors.primary : AppColors.textSecondary,
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _StepOneBloodAndUrgency extends StatelessWidget {
  const _StepOneBloodAndUrgency({
    required this.bloodTypes,
    required this.selectedBloodType,
    required this.selectedUrgency,
    required this.onSelectBloodType,
    required this.onSelectUrgency,
  });

  final List<String> bloodTypes;
  final String selectedBloodType;
  final UrgencyLevel selectedUrgency;
  final ValueChanged<String> onSelectBloodType;
  final ValueChanged<UrgencyLevel> onSelectUrgency;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'İhtiyaç Duyulan Kan Grubu',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.sm,
          children: bloodTypes.map((type) {
            final isSelected = type == selectedBloodType;
            return SizedBox(
              width: 72,
              height: 48,
              child: ChoiceChip(
                label: Center(child: Text(type)),
                selected: isSelected,
                selectedColor: AppColors.primary,
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : AppColors.secondary,
                  fontWeight: FontWeight.bold,
                ),
                onSelected: (_) => onSelectBloodType(type),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: AppSpacing.lg),
        Text(
          'Aciliyet Seviyesi',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppSpacing.sm),
        ...UrgencyLevel.values.map((level) {
          final isSelected = level == selectedUrgency;
          return Card(
            margin: const EdgeInsets.only(bottom: AppSpacing.sm),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: ListTile(
              minVerticalPadding: AppSpacing.sm,
              leading: Icon(
                Icons.warning_amber_rounded,
                color: isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
              title: Text(
                level.label,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(level.description),
              trailing: isSelected
                  ? const Icon(Icons.check_circle, color: AppColors.primary)
                  : null,
              onTap: () => onSelectUrgency(level),
            ),
          );
        }),
      ],
    );
  }
}

class _StepTwoLocationConfirm extends StatelessWidget {
  const _StepTwoLocationConfirm({
    required this.latitude,
    required this.longitude,
    required this.locationLabel,
    required this.isLocating,
    required this.onUseGps,
    required this.onMapTap,
  });

  final double latitude;
  final double longitude;
  final String locationLabel;
  final bool isLocating;
  final VoidCallback onUseGps;
  final void Function(double lat, double lng) onMapTap;

  @override
  Widget build(BuildContext context) {
    final point = LatLng(latitude, longitude);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Konum Doğrulama',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Mevcut GPS konumunuzu kullanın veya haritaya dokunarak konumu seçin.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          height: 48,
          child: OutlinedButton.icon(
            onPressed: isLocating ? null : onUseGps,
            icon: isLocating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.my_location),
            label: const Text('Otomatik GPS Konumunu Al'),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 240,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: FlutterMap(
              options: MapOptions(
                initialCenter: point,
                initialZoom: 14,
                onTap: (_, tappedPoint) =>
                    onMapTap(tappedPoint.latitude, tappedPoint.longitude),
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                  userAgentPackageName: 'com.akillikanbagisi.app',
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: point,
                      width: 48,
                      height: 48,
                      child: const Icon(
                        Icons.location_on,
                        color: AppColors.primary,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          'Seçili Konum: $locationLabel',
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: AppColors.secondary,
          ),
        ),
      ],
    );
  }
}

class _StepThreeConfirmation extends StatelessWidget {
  const _StepThreeConfirmation({required this.state});

  final BloodRequestState state;

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Talep Özeti',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const Divider(height: AppSpacing.lg),
            _SummaryRow(label: 'Kan Grubu', value: state.selectedBloodType),
            const SizedBox(height: AppSpacing.sm),
            _SummaryRow(
              label: 'Aciliyet',
              value: state.selectedUrgency.label,
            ),
            const SizedBox(height: AppSpacing.sm),
            _SummaryRow(label: 'Konum', value: state.locationLabel),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 96,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.secondary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
