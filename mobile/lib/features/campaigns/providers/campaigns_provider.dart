import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/campaign_models.dart';

class CampaignsState {
  const CampaignsState({
    required this.groups,
    required this.busRequests,
    this.joinedGroupCode,
    this.categoryFilter,
  });

  final List<CampaignGroup> groups;
  final List<MobileBusRequest> busRequests;
  final String? joinedGroupCode;
  final InstitutionCategory? categoryFilter;

  CampaignGroup? get joinedGroup {
    if (joinedGroupCode == null) return null;
    for (final g in groups) {
      if (g.code.toUpperCase() == joinedGroupCode!.toUpperCase()) return g;
    }
    return null;
  }

  /// Toplam üniteye göre azalan sıralı liderlik tablosu.
  List<CampaignGroup> get leaderboard {
    final filtered = categoryFilter == null
        ? [...groups]
        : groups.where((g) => g.category == categoryFilter).toList();
    filtered.sort((a, b) => b.currentUnits.compareTo(a.currentUnits));
    return filtered;
  }

  int get pendingBusRequestCount =>
      busRequests.where((r) => r.status == MobileBusRequestStatus.pending).length;

  CampaignsState copyWith({
    List<CampaignGroup>? groups,
    List<MobileBusRequest>? busRequests,
    String? joinedGroupCode,
    InstitutionCategory? categoryFilter,
    bool clearCategoryFilter = false,
  }) {
    return CampaignsState(
      groups: groups ?? this.groups,
      busRequests: busRequests ?? this.busRequests,
      joinedGroupCode: joinedGroupCode ?? this.joinedGroupCode,
      categoryFilter:
          clearCategoryFilter ? null : (categoryFilter ?? this.categoryFilter),
    );
  }
}

class CampaignsNotifier extends StateNotifier<CampaignsState> {
  CampaignsNotifier(this._ref) : super(_initialState());

  final Ref _ref;

  static CampaignsState _initialState() {
    final now = DateTime.now();
    return CampaignsState(
      groups: const [
        CampaignGroup(
          id: 'cmp-itu',
          code: 'ITU-2026',
          institutionName: 'İstanbul Teknik Üniversitesi',
          category: InstitutionCategory.university,
          city: 'İstanbul',
          currentUnits: 486,
          targetUnits: 600,
          participantCount: 412,
          badgeLabel: 'Altın Kampüs',
        ),
        CampaignGroup(
          id: 'cmp-odtu',
          code: 'ODTU-KAN',
          institutionName: 'Orta Doğu Teknik Üniversitesi',
          category: InstitutionCategory.university,
          city: 'Ankara',
          currentUnits: 442,
          targetUnits: 550,
          participantCount: 378,
          badgeLabel: 'Umut Elçisi',
        ),
        CampaignGroup(
          id: 'cmp-thy',
          code: 'THY-GONULLU',
          institutionName: 'Türk Hava Yolları Gönüllüleri',
          category: InstitutionCategory.corporate,
          city: 'İstanbul',
          currentUnits: 520,
          targetUnits: 650,
          participantCount: 465,
          badgeLabel: 'Kurumsal Lider',
        ),
        CampaignGroup(
          id: 'cmp-aselsan',
          code: 'ASELSAN-26',
          institutionName: 'ASELSAN Kurumsal Bağış Ağı',
          category: InstitutionCategory.corporate,
          city: 'Ankara',
          currentUnits: 318,
          targetUnits: 400,
          participantCount: 289,
          badgeLabel: 'Gümüş Kurum',
        ),
        CampaignGroup(
          id: 'cmp-ege',
          code: 'EGE-UMUT',
          institutionName: 'Ege Üniversitesi Kampüsü',
          category: InstitutionCategory.university,
          city: 'İzmir',
          currentUnits: 294,
          targetUnits: 400,
          participantCount: 261,
          badgeLabel: 'Gümüş Kampüs',
        ),
      ],
      busRequests: [
        MobileBusRequest(
          id: 'mbus-seed-1',
          institutionName: 'İstanbul Teknik Üniversitesi (Ayazağa Kampüsü)',
          contactNameMasked: PrivacyMasker.maskName('Deniz Aksoy'),
          contactPhoneMasked: PrivacyMasker.maskPhone('05324418820'),
          city: 'İstanbul',
          campusAddress: 'Ayazağa Yerleşkesi, MED Binası Önü',
          targetDate: now.add(const Duration(days: 5)),
          estimatedDonors: 120,
          status: MobileBusRequestStatus.pending,
          createdAt: now.subtract(const Duration(hours: 3)),
        ),
      ],
    );
  }

  /// Üniversite / Kurum Kodu ile kampanya grubuna katılır.
  CampaignGroup? joinByCode(String rawCode) {
    final normalized = rawCode.trim().toUpperCase();
    if (normalized.isEmpty) return null;

    CampaignGroup? matched;
    final alreadyJoined =
        state.joinedGroupCode?.toUpperCase() == normalized;

    final updatedGroups = <CampaignGroup>[];
    for (final group in state.groups) {
      if (group.code.toUpperCase() == normalized) {
        final next = alreadyJoined
            ? group
            : group.copyWith(participantCount: group.participantCount + 1);
        matched = next;
        updatedGroups.add(next);
      } else {
        updatedGroups.add(group);
      }
    }

    if (matched == null) return null;

    state = state.copyWith(
      groups: updatedGroups,
      joinedGroupCode: matched.code,
    );
    return matched;
  }

  void setCategoryFilter(InstitutionCategory? filter) {
    if (filter == null) {
      state = state.copyWith(clearCategoryFilter: true);
    } else {
      state = state.copyWith(categoryFilter: filter);
    }
  }

  /// Mobil Kan Otobüsü talep formu gönderimi (Komuta Merkezi kuyruğuna düşer + Audit Log).
  MobileBusRequest submitMobileBusRequest({
    required String institutionName,
    required String contactName,
    required String contactPhone,
    required String city,
    required String campusAddress,
    required DateTime targetDate,
    required int estimatedDonors,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final request = MobileBusRequest(
      id: 'mbus-${current.microsecondsSinceEpoch}',
      institutionName: institutionName.trim(),
      contactNameMasked: PrivacyMasker.maskName(contactName),
      contactPhoneMasked: PrivacyMasker.maskPhone(contactPhone),
      city: city.trim(),
      campusAddress: campusAddress.trim(),
      targetDate: targetDate,
      estimatedDonors: estimatedDonors.clamp(10, 2000),
      status: MobileBusRequestStatus.pending,
      createdAt: current,
    );

    state = state.copyWith(busRequests: [request, ...state.busRequests]);

    _ref.read(auditLogProvider.notifier).record(
          action: AuditAction.mobileBusRequested,
          actorName: contactName,
          actorRole: 'institution',
          targetId: request.id,
          detail:
              '${request.institutionName} (${request.city}) — ${request.estimatedDonors} tahmini bağışçı için Mobil Kan Otobüsü talebi açıldı.',
          timestamp: current,
        );

    return request;
  }

  /// Ulusal Komuta Merkezi'nin Mobil Kan Otobüsü talebini yönetmesi (Onayla / Planla / Reddet).
  MobileBusRequest? updateBusRequestStatus({
    required String requestId,
    required MobileBusRequestStatus status,
    String actorName = 'Ulusal Komuta Merkezi',
    String? decisionNote,
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    MobileBusRequest? updated;

    final nextList = <MobileBusRequest>[];
    for (final req in state.busRequests) {
      if (req.id == requestId) {
        updated = req.copyWith(status: status, decisionNote: decisionNote);
        nextList.add(updated);
      } else {
        nextList.add(req);
      }
    }

    if (updated == null) return null;
    state = state.copyWith(busRequests: nextList);

    final action = switch (status) {
      MobileBusRequestStatus.approved => AuditAction.mobileBusApproved,
      MobileBusRequestStatus.planned => AuditAction.mobileBusPlanned,
      MobileBusRequestStatus.rejected => AuditAction.mobileBusRejected,
      MobileBusRequestStatus.pending => AuditAction.mobileBusRequested,
    };

    _ref.read(auditLogProvider.notifier).record(
          action: action,
          actorName: actorName,
          actorRole: 'admin',
          targetId: updated.id,
          detail:
              '${updated.institutionName} (${updated.city}) talebi "${status.label}" olarak güncellendi.',
          timestamp: current,
        );

    return updated;
  }
}

final campaignsProvider =
    StateNotifierProvider<CampaignsNotifier, CampaignsState>((ref) {
  return CampaignsNotifier(ref);
});
