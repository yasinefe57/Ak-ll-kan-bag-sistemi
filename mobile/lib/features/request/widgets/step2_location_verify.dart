import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/blood_request_model.dart';
import '../providers/emergency_request_provider.dart';

/// Adım 2: Hastane Adı, Bölüm, Hasta Protokol/Barkod Numarası (zorunlu)
/// ve GPS / harita konum doğrulama.
class Step2LocationVerify extends ConsumerStatefulWidget {
  const Step2LocationVerify({super.key});

  @override
  ConsumerState<Step2LocationVerify> createState() =>
      _Step2LocationVerifyState();
}

class _Step2LocationVerifyState extends ConsumerState<Step2LocationVerify> {
  final MapController _pickerMapController = MapController();
  late final TextEditingController _hospitalController;
  late final TextEditingController _protocolController;
  late final TextEditingController _areaController;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(emergencyRequestWizardProvider);
    _hospitalController = TextEditingController(text: initial.hospitalName);
    _protocolController = TextEditingController(text: initial.protocolNo);
    _areaController = TextEditingController(text: initial.approximateArea);
  }

  @override
  void dispose() {
    _pickerMapController.dispose();
    _hospitalController.dispose();
    _protocolController.dispose();
    _areaController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final selectedLocation = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.selectedLocation),
    );
    final selectedDepartment = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.department),
    );
    final isGpsVerified = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.isGpsVerified),
    );
    final isLocating = ref.watch(
      emergencyRequestWizardProvider.select((s) => s.isLocating),
    );
    final notifier = ref.read(emergencyRequestWizardProvider.notifier);

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.md),
      children: [
        Text(
          'Hastane, Bölüm & Protokol Doğrulama',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'Sahte talepleri engellemek için Hastane Adı, Bölüm ve Hasta Protokol/Barkod Numarası zorunludur. Talep hastane onayı sonrası yayına alınır.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('request_hospital_field'),
          controller: _hospitalController,
          onChanged: notifier.setHospitalName,
          decoration: const InputDecoration(
            labelText: 'Hastane veya Kan Merkezi Adı *',
            hintText: 'Örn. İstanbul Tıp Fakültesi Hastanesi',
            prefixIcon: Icon(Icons.local_hospital_outlined),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        DropdownButtonFormField<String>(
          key: const Key('request_department_dropdown'),
          value: kHospitalDepartments.contains(selectedDepartment)
              ? selectedDepartment
              : kHospitalDepartments.first,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Bölüm / Servis *',
            prefixIcon: Icon(Icons.medical_services_outlined),
          ),
          items: [
            for (final dept in kHospitalDepartments)
              DropdownMenuItem(value: dept, child: Text(dept)),
          ],
          onChanged: (value) {
            if (value != null) notifier.setDepartment(value);
          },
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('request_protocol_field'),
          controller: _protocolController,
          textCapitalization: TextCapitalization.characters,
          onChanged: notifier.setProtocolNo,
          decoration: const InputDecoration(
            labelText: 'Hasta Protokol / Barkod Numarası *',
            hintText: 'Örn. PRT-2026-9045',
            helperText:
                'Hastane onayı için zorunludur; kamuya KVKK maskeli gösterilir.',
            prefixIcon: Icon(Icons.qr_code_2_outlined),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: isLocating
                ? null
                : () async {
                    await notifier.verifyWithGps();
                    if (!mounted) return;
                    final updated = ref.read(emergencyRequestWizardProvider);
                    _pickerMapController.move(updated.selectedLocation, 14.0);
                    _areaController.text = updated.approximateArea;
                  },
            icon: isLocating
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    isGpsVerified ? Icons.verified : Icons.my_location,
                    color: isGpsVerified
                        ? AppTheme.successGreen
                        : AppTheme.darkNavy,
                  ),
            label: Text(
              isLocating
                  ? 'GPS Konumu Alınıyor...'
                  : isGpsVerified
                      ? 'GPS Konumu Doğrulandı (Yenile)'
                      : 'Otomatik GPS ile Konum Al',
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: SizedBox(
            height: 200,
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _pickerMapController,
                  options: MapOptions(
                    initialCenter: selectedLocation,
                    initialZoom: 13.0,
                    onTap: (_, point) {
                      notifier.setLocationFromMap(point);
                      _areaController.text = ref
                          .read(emergencyRequestWizardProvider)
                          .approximateArea;
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.akillikanbagisi.mobile',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: selectedLocation,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            size: 42,
                            color: AppTheme.primaryRed,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  left: AppSpacing.sm,
                  top: AppSpacing.sm,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.darkNavy.withOpacity(0.88),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'Seçmek için haritaya dokunun',
                      style: TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _areaController,
          onChanged: notifier.setApproximateArea,
          decoration: const InputDecoration(
            labelText: 'Yaklaşık Bölge / Semt (KVKK Uyumlu)',
            hintText: 'Örn. Fatih / Çapa Bölgesi',
            prefixIcon: Icon(Icons.map_outlined),
          ),
        ),
      ],
    );
  }
}
