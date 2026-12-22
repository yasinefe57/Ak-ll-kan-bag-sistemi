import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/iso15189_calibration_models.dart';

/// Faz V2-14: ISO 15189 Merkez Akreditasyon, Cihaz Kalibrasyon ve EQA Denetim Servisi.
class Iso15189CalibrationNotifier extends StateNotifier<Iso15189State> {
  Iso15189CalibrationNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static Iso15189State _initialState() {
    final now = DateTime.now();
    return Iso15189State(
      lastAuditRunAt: null,
      blockedDeviceIdsLogged: const {},
      devices: [
        IsoCalibrationDevice(
          id: 'iso-ref-01',
          deviceCode: 'DOLAP-ANK-01',
          name: 'Kan Muhafaza Soğutucu Dolap (+4°C)',
          deviceType: IsoDeviceType.refrigerator,
          centerName: 'Ankara Bölge Kan Merkezi',
          lastCalibrationDate: now.subtract(const Duration(days: 85)),
          nextCalibrationDate: now.add(const Duration(days: 95)),
          eqaScorePercent: 99.4,
          eqaResult: EqaResult.passed,
          isUsageBlocked: false,
          maintenanceNote: 'Sıcaklık probu ve alarm rölesi doğrulandı.',
        ),
        IsoCalibrationDevice(
          id: 'iso-cnt-02',
          deviceCode: 'SNT-IST-04',
          name: 'Yüksek Kapasiteli Kan Bileşeni Santrifüjü',
          deviceType: IsoDeviceType.centrifuge,
          centerName: 'İstanbul Çapa Kan Merkezi',
          lastCalibrationDate: now.subtract(const Duration(days: 172)),
          nextCalibrationDate: now.add(const Duration(days: 8)),
          eqaScorePercent: 94.8,
          eqaResult: EqaResult.borderline,
          isUsageBlocked: false,
          maintenanceNote: 'RPM kalibrasyon tarihi 8 gün içinde doluyor.',
        ),
        IsoCalibrationDevice(
          id: 'iso-nat-03',
          deviceCode: 'NAT-IZM-02',
          name: 'Otomatik NAT/ELISA Tarama Analizörü',
          deviceType: IsoDeviceType.screeningAnalyzer,
          centerName: 'İzmir Bölge Tarama Laboratuvarı',
          lastCalibrationDate: now.subtract(const Duration(days: 185)),
          nextCalibrationDate: now.subtract(const Duration(days: 5)),
          eqaScorePercent: 89.2,
          eqaResult: EqaResult.failed,
          isUsageBlocked: true,
          maintenanceNote:
              'Kalibrasyon süresi 5 gün geçti — ISO 15189 gereği kullanım kısıtlandı.',
        ),
        IsoCalibrationDevice(
          id: 'iso-nat-04',
          deviceCode: 'NAT-ANK-07',
          name: 'Kemilüminesans ELISA Tarama Sistemi',
          deviceType: IsoDeviceType.screeningAnalyzer,
          centerName: 'Ankara Bölge Tarama Laboratuvarı',
          lastCalibrationDate: now.subtract(const Duration(days: 40)),
          nextCalibrationDate: now.add(const Duration(days: 140)),
          eqaScorePercent: 99.1,
          eqaResult: EqaResult.passed,
          isUsageBlocked: false,
          maintenanceNote: 'EQA dış kalite kontrol %99.1 uyumlu.',
        ),
      ],
    );
  }

  /// Tüm cihazları kalibrasyon tarihine göre denetler; süresi geçen cihazlara
  /// otomatik kırmızı blokaj uygular ve değiştirilemez Audit Log kaydı üretir.
  int runCalibrationAuditCheck({
    required String actorName,
    required String actorRole,
    DateTime? referenceTime,
  }) {
    if (actorRole != 'hospital' &&
        actorRole != 'ministry' &&
        actorRole != 'system') {
      return 0;
    }

    final now = referenceTime ?? DateTime.now();
    final newlyBlockedIds = <String>{...state.blockedDeviceIdsLogged};
    var blockedInThisRun = 0;

    final updatedDevices = state.devices.map((device) {
      final remaining = device.daysRemaining(now);
      if (remaining < 0) {
        if (!newlyBlockedIds.contains(device.id)) {
          newlyBlockedIds.add(device.id);
          blockedInThisRun++;
          _ref.read(auditLogProvider.notifier).record(
                action: AuditAction.iso15189DeviceBlocked,
                actorName: actorName,
                actorRole: actorRole,
                targetId: device.deviceCode,
                detail:
                    '${device.name} (${device.centerName}) kalibrasyon süresi ${remaining.abs()} gün geçtiği için otomatik kullanım kısıtlaması (kırmızı blokaj) uygulandı.',
                timestamp: now,
              );
        }
        return device.copyWith(isUsageBlocked: true);
      }
      return device;
    }).toList();

    state = state.copyWith(
      devices: updatedDevices,
      lastAuditRunAt: now,
      blockedDeviceIdsLogged: newlyBlockedIds,
    );

    return blockedInThisRun;
  }

  /// Süresi geçen veya yaklaşan cihazın kalibrasyonunu yeniler ve blokajı kaldırır.
  bool renewDeviceCalibration({
    required String deviceId,
    required String actorName,
    required String actorRole,
    int validDays = 180,
  }) {
    if (actorRole != 'hospital' && actorRole != 'ministry') {
      return false;
    }

    final idx = state.devices.indexWhere((d) => d.id == deviceId);
    if (idx == -1) return false;

    final now = DateTime.now();
    final target = state.devices[idx];
    final updated = target.copyWith(
      lastCalibrationDate: now,
      nextCalibrationDate: now.add(Duration(days: validDays)),
      eqaScorePercent: 99.0,
      eqaResult: EqaResult.passed,
      isUsageBlocked: false,
      maintenanceNote: 'ISO 15189 kalibrasyonu yenilendi ve onaylandı.',
    );

    final nextDevices = [...state.devices];
    nextDevices[idx] = updated;
    final nextLogged = {...state.blockedDeviceIdsLogged}..remove(deviceId);

    state = state.copyWith(
      devices: nextDevices,
      blockedDeviceIdsLogged: nextLogged,
    );

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.iso15189CalibrationRenewed,
          actorName: actorName,
          actorRole: actorRole,
          targetId: target.deviceCode,
          detail:
              '${target.name} kalibrasyonu yenilendi; kullanım kısıtlaması kaldırıldı (Geçerlilik: $validDays gün).',
          timestamp: now,
        );

    return true;
  }
}

final iso15189CalibrationProvider =
    StateNotifierProvider<Iso15189CalibrationNotifier, Iso15189State>((ref) {
  return Iso15189CalibrationNotifier(ref);
});
