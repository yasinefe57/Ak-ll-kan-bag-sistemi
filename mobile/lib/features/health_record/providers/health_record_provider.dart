import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../auth/providers/auth_provider.dart';
import '../models/health_record_models.dart';

class HealthRecordState {
  const HealthRecordState({
    required this.vitals,
    required this.serologyTests,
    required this.emergencyCard,
    this.isSyncingEnabiz = false,
    this.lastEnabizSyncAt,
    this.enabizSyncSource,
  });

  final List<VitalMeasurement> vitals;
  final List<SerologyTestItem> serologyTests;
  final EmergencyHealthCard emergencyCard;
  final bool isSyncingEnabiz;
  final DateTime? lastEnabizSyncAt;
  final String? enabizSyncSource;

  HealthRecordState copyWith({
    List<VitalMeasurement>? vitals,
    List<SerologyTestItem>? serologyTests,
    EmergencyHealthCard? emergencyCard,
    bool? isSyncingEnabiz,
    DateTime? lastEnabizSyncAt,
    String? enabizSyncSource,
  }) {
    return HealthRecordState(
      vitals: vitals ?? this.vitals,
      serologyTests: serologyTests ?? this.serologyTests,
      emergencyCard: emergencyCard ?? this.emergencyCard,
      isSyncingEnabiz: isSyncingEnabiz ?? this.isSyncingEnabiz,
      lastEnabizSyncAt: lastEnabizSyncAt ?? this.lastEnabizSyncAt,
      enabizSyncSource: enabizSyncSource ?? this.enabizSyncSource,
    );
  }
}

class HealthRecordNotifier extends StateNotifier<HealthRecordState> {
  HealthRecordNotifier() : super(_buildDefaultState());

  static HealthRecordState _buildDefaultState() {
    final lastDate = DateTime.now().subtract(const Duration(days: 62));
    return HealthRecordState(
      vitals: [
        VitalMeasurement(
          label: 'Hemoglobin (Hb)',
          value: '14.6',
          unit: 'g/dL',
          referenceRange: '12.5 – 18.0 g/dL',
          isNormal: true,
          measuredAt: lastDate,
        ),
        VitalMeasurement(
          label: 'Kan Basıncı',
          value: '120 / 78',
          unit: 'mmHg',
          referenceRange: '90/60 – 140/90 mmHg',
          isNormal: true,
          measuredAt: lastDate,
        ),
        VitalMeasurement(
          label: 'Nabız',
          value: '72',
          unit: 'atım/dk',
          referenceRange: '50 – 100 atım/dk',
          isNormal: true,
          measuredAt: lastDate,
        ),
        VitalMeasurement(
          label: 'Vücut Isısı',
          value: '36.6',
          unit: '°C',
          referenceRange: '36.0 – 37.5 °C',
          isNormal: true,
          measuredAt: lastDate,
        ),
      ],
      serologyTests: [
        SerologyTestItem(
          testName: 'HBsAg (Hepatit B)',
          result: 'Negatif',
          isSafe: true,
          testedAt: lastDate,
        ),
        SerologyTestItem(
          testName: 'Anti-HCV (Hepatit C)',
          result: 'Negatif',
          isSafe: true,
          testedAt: lastDate,
        ),
        SerologyTestItem(
          testName: 'Anti-HIV 1/2',
          result: 'Negatif',
          isSafe: true,
          testedAt: lastDate,
        ),
        SerologyTestItem(
          testName: 'Sifiliz (RPR / VDRL)',
          result: 'Negatif',
          isSafe: true,
          testedAt: lastDate,
        ),
      ],
      emergencyCard: const EmergencyHealthCard(),
    );
  }

  void updateEmergencyCard(EmergencyHealthCard card) {
    state = state.copyWith(emergencyCard: card);
  }

  /// e-Nabız Tahlil Senkronizasyonu (Simülasyon / Mock):
  /// Güncel hemogram (Hb, Htc, Trombosit, Ferritin) ve seroloji kayıtlarını
  /// tarih damgasıyla günceller. Gerçek Bakanlık API'si çağrılmaz.
  Future<void> syncFromEnabiz({
    Duration delay = const Duration(milliseconds: 650),
  }) async {
    if (state.isSyncingEnabiz) return;
    state = state.copyWith(isSyncingEnabiz: true);

    if (delay > Duration.zero) {
      await Future<void>.delayed(delay);
    }

    if (!mounted) return;
    final syncedAt = DateTime.now();

    state = state.copyWith(
      isSyncingEnabiz: false,
      lastEnabizSyncAt: syncedAt,
      enabizSyncSource: 'e-Nabız Laboratuvar Entegrasyonu (Simülasyon)',
      vitals: [
        VitalMeasurement(
          label: 'Hemoglobin (Hb)',
          value: '14.9',
          unit: 'g/dL',
          referenceRange: '12.5 – 18.0 g/dL',
          isNormal: true,
          measuredAt: syncedAt,
        ),
        VitalMeasurement(
          label: 'Hematokrit (Htc)',
          value: '43.8',
          unit: '%',
          referenceRange: '38.0 – 52.0 %',
          isNormal: true,
          measuredAt: syncedAt,
        ),
        VitalMeasurement(
          label: 'Trombosit (PLT)',
          value: '248',
          unit: '×10³/µL',
          referenceRange: '150 – 450 ×10³/µL',
          isNormal: true,
          measuredAt: syncedAt,
        ),
        VitalMeasurement(
          label: 'Ferritin',
          value: '68',
          unit: 'ng/mL',
          referenceRange: '24 – 336 ng/mL',
          isNormal: true,
          measuredAt: syncedAt,
        ),
        VitalMeasurement(
          label: 'Kan Basıncı',
          value: '118 / 76',
          unit: 'mmHg',
          referenceRange: '90/60 – 140/90 mmHg',
          isNormal: true,
          measuredAt: syncedAt,
        ),
        VitalMeasurement(
          label: 'Nabız',
          value: '70',
          unit: 'atım/dk',
          referenceRange: '50 – 100 atım/dk',
          isNormal: true,
          measuredAt: syncedAt,
        ),
      ],
      serologyTests: [
        SerologyTestItem(
          testName: 'HBsAg (Hepatit B)',
          result: 'Negatif',
          isSafe: true,
          testedAt: syncedAt,
        ),
        SerologyTestItem(
          testName: 'Anti-HCV (Hepatit C)',
          result: 'Negatif',
          isSafe: true,
          testedAt: syncedAt,
        ),
        SerologyTestItem(
          testName: 'Anti-HIV 1/2',
          result: 'Negatif',
          isSafe: true,
          testedAt: syncedAt,
        ),
        SerologyTestItem(
          testName: 'Sifiliz (RPR / VDRL)',
          result: 'Negatif',
          isSafe: true,
          testedAt: syncedAt,
        ),
        SerologyTestItem(
          testName: 'NAT Tarama (HBV/HCV/HIV)',
          result: 'Negatif',
          isSafe: true,
          testedAt: syncedAt,
        ),
      ],
    );
  }
}

final healthRecordProvider =
    StateNotifierProvider<HealthRecordNotifier, HealthRecordState>((ref) {
  ref.watch(authProvider.select((s) => s.user?.email));
  return HealthRecordNotifier();
});
