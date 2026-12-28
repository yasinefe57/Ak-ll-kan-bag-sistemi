import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/autologous_donation_models.dart';

class AutologousDonationState {
  const AutologousDonationState({
    required this.records,
    this.lastError,
  });

  final List<AutologousDonationRecord> records;
  final String? lastError;

  AutologousDonationState copyWith({
    List<AutologousDonationRecord>? records,
    String? lastError,
    bool clearError = false,
  }) {
    return AutologousDonationState(
      records: records ?? this.records,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class AutologousDonationNotifier
    extends StateNotifier<AutologousDonationState> {
  AutologousDonationNotifier([this._ref])
      : super(
          AutologousDonationState(
            records: [
              AutologousDonationRecord(
                id: 'aut_1',
                maskedPatientName: PrivacyMasker.maskName('Ayşe Demir'),
                protocolNo: 'PRT-2026-8841',
                bloodGroup: '0- (Bombay Fenotipi - Oh)',
                plannedSurgeryDate:
                    DateTime.now().add(const Duration(days: 9)),
                unitBarcode: '=T202600918452',
                collectedAt:
                    DateTime.now().subtract(const Duration(days: 6)),
                shelfLifeDays: 35,
                isReservationLocked: true,
                hospitalName: 'Ankara Bilkent Şehir Hastanesi',
                status: AutologousStatus.collectedAndLocked,
              ),
            ],
          ),
        );

  final Ref? _ref;
  int _seq = 918453;

  AutologousDonationRecord? createAutologousReservation({
    required String actorRole,
    required String patientFullName,
    required String protocolNo,
    required String bloodGroup,
    required DateTime plannedSurgeryDate,
    required String hospitalName,
    bool physicianApprovalConfirmed = false,
    int shelfLifeDays = 35,
  }) {
    if (!isAuthorizedAutologousRole(actorRole)) {
      state = state.copyWith(
        lastError:
            'RBAC Engeli: Otolog rezervasyon kilidi yalnızca Hastane / Kan Merkezi Yetkilisi veya Hekim yetkisiyle oluşturulabilir.',
      );
      return null;
    }

    if (patientFullName.trim().isEmpty || protocolNo.trim().isEmpty) {
      state = state.copyWith(
        lastError: 'Hasta Adı ve Protokol No alanları zorunludur.',
      );
      return null;
    }

    if (!kRareAutologousBloodGroups.contains(bloodGroup)) {
      state = state.copyWith(
        lastError:
            'İsraf Önleme Kuralı: Yalnızca nadir fenotip veya çoklu antikor bulunan özel vakalar için otolog kilit oluşturulabilir.',
      );
      return null;
    }

    if (!physicianApprovalConfirmed) {
      state = state.copyWith(
        lastError:
            'Hekim Onayı Gerekli: Nadir kan grubu / çoklu antikor ve hekim onayı beyanı işaretlenmeden kilit oluşturulamaz.',
      );
      return null;
    }

    _seq += 1;
    final barcode = '=T202600$_seq';
    final record = AutologousDonationRecord(
      id: 'aut_${DateTime.now().millisecondsSinceEpoch}',
      maskedPatientName: PrivacyMasker.maskName(patientFullName),
      protocolNo: protocolNo.trim().toUpperCase(),
      bloodGroup: bloodGroup,
      plannedSurgeryDate: plannedSurgeryDate,
      unitBarcode: barcode,
      collectedAt: DateTime.now(),
      shelfLifeDays: shelfLifeDays,
      isReservationLocked: true,
      hospitalName: hospitalName,
      status: AutologousStatus.collectedAndLocked,
    );

    _ref?.read(auditLogProvider.notifier).record(
          action: AuditAction.autologousReservationLocked,
          actorName: hospitalName,
          actorRole: actorRole,
          targetId: record.id,
          detail:
              'Otolog ünite $barcode (${record.maskedPatientName}, ${record.protocolNo}) rezervasyon kilidiyle ayrıldı.',
        );

    state = state.copyWith(
      records: [record, ...state.records],
      clearError: true,
    );
    return record;
  }

  /// Rezervasyon kilidini doğrular: başka bir hasta protokolüne tahsisi engeller.
  bool verifyExclusiveLock(String recordId, String candidateProtocolNo) {
    final idx = state.records.indexWhere((r) => r.id == recordId);
    if (idx < 0) return false;
    return state.records[idx].isAuthorizedForPatient(candidateProtocolNo);
  }
}

final autologousDonationProvider =
    StateNotifierProvider<AutologousDonationNotifier, AutologousDonationState>(
        (ref) {
  return AutologousDonationNotifier(ref);
});
