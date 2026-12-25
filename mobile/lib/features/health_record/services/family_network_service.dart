import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../models/family_network_models.dart';

class FamilyNetworkState {
  const FamilyNetworkState({
    required this.members,
    this.broadcasts = const [],
    this.lastError,
  });

  final List<FamilyMember> members;
  final List<FamilyEmergencyBroadcast> broadcasts;
  final String? lastError;

  FamilyNetworkState copyWith({
    List<FamilyMember>? members,
    List<FamilyEmergencyBroadcast>? broadcasts,
    String? lastError,
    bool clearError = false,
  }) {
    return FamilyNetworkState(
      members: members ?? this.members,
      broadcasts: broadcasts ?? this.broadcasts,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}

class FamilyNetworkNotifier extends StateNotifier<FamilyNetworkState> {
  FamilyNetworkNotifier([this._ref])
      : super(
          FamilyNetworkState(
            members: [
              FamilyMember(
                id: 'fm_1',
                fullName: 'Ayşe Yılmaz',
                relation: FamilyRelation.spouse,
                bloodGroup: 'A+',
                medicalNote: 'Penisilin alerjisi',
                kvkkConsentGranted: true,
                consentDate: DateTime(2026, 11, 10),
              ),
              FamilyMember(
                id: 'fm_2',
                fullName: 'Mehmet Yılmaz',
                relation: FamilyRelation.sibling,
                bloodGroup: '0-',
                medicalNote: 'Kronik rahatsızlık yok',
                kvkkConsentGranted: true,
                consentDate: DateTime(2026, 11, 12),
              ),
            ],
          ),
        );

  final Ref? _ref;

  bool addMember({
    required String fullName,
    required FamilyRelation relation,
    required String bloodGroup,
    required String medicalNote,
    required bool kvkkConsentGranted,
  }) {
    if (!kvkkConsentGranted) {
      state = state.copyWith(
        lastError:
            'KVKK açık rıza onayı olmadan aile/yakın çevre kaydı eklenemez.',
      );
      return false;
    }
    final trimmed = fullName.trim();
    if (trimmed.isEmpty) {
      state = state.copyWith(lastError: 'Lütfen ad soyad girin.');
      return false;
    }

    final member = FamilyMember(
      id: 'fm_${DateTime.now().millisecondsSinceEpoch}',
      fullName: trimmed,
      relation: relation,
      bloodGroup: bloodGroup,
      medicalNote: medicalNote.trim().isEmpty
          ? 'Belirtilmedi'
          : medicalNote.trim(),
      kvkkConsentGranted: true,
      consentDate: DateTime.now(),
    );

    _ref?.read(auditLogProvider.notifier).record(
          action: AuditAction.familyNetworkAlertSent,
          actorName: 'Sağlık Dosyası Sahibi',
          actorRole: 'donor',
          targetId: member.id,
          detail:
              '${relation.label} ($bloodGroup) KVKK onayı ile aile ağına eklendi.',
        );

    state = state.copyWith(
      members: [member, ...state.members],
      clearError: true,
    );
    return true;
  }

  void removeMember(String id) {
    state = state.copyWith(
      members: [
        for (final m in state.members)
          if (m.id != id) m,
      ],
      clearError: true,
    );
  }

  FamilyEmergencyBroadcast? sendEmergencyAlertToNetwork({
    required String bloodGroupNeeded,
    required String locationSummary,
  }) {
    final consentedMembers =
        state.members.where((m) => m.kvkkConsentGranted).toList();
    if (consentedMembers.isEmpty) {
      state = state.copyWith(
        lastError: 'Bildirim gönderilecek KVKK onaylı aile üyesi bulunmuyor.',
      );
      return null;
    }

    final broadcast = FamilyEmergencyBroadcast(
      id: 'feb_${DateTime.now().millisecondsSinceEpoch}',
      sentAt: DateTime.now(),
      bloodGroupNeeded: bloodGroupNeeded,
      locationSummary: locationSummary.trim().isEmpty
          ? 'Ankara Merkez (Konum Paylaşıldı)'
          : locationSummary.trim(),
      recipientCount: consentedMembers.length,
      statusLabel:
          '${consentedMembers.length} aile/yakın üyeye konum + $bloodGroupNeeded acil çağrısı iletildi (Simülasyon)',
    );

    _ref?.read(auditLogProvider.notifier).record(
          action: AuditAction.familyNetworkAlertSent,
          actorName: 'Sağlık Dosyası Sahibi',
          actorRole: 'donor',
          targetId: broadcast.id,
          detail:
              '${consentedMembers.length} üyeye acil konum + $bloodGroupNeeded çağrısı gönderildi.',
        );

    state = state.copyWith(
      broadcasts: [broadcast, ...state.broadcasts],
      clearError: true,
    );
    return broadcast;
  }
}

final familyNetworkProvider =
    StateNotifierProvider<FamilyNetworkNotifier, FamilyNetworkState>((ref) {
  return FamilyNetworkNotifier(ref);
});
