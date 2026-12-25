/// Faz V2-16: Gönüllü Kan Elçisi (Muhtarlık / Üniversite Kulübü / STK Temsilcisi) modelleri.
/// KVKK gereği bağışçı PII verisi tutulmaz; yalnızca anonim etki sayaçları işlenir.
enum AmbassadorType {
  muhtarlik('Muhtarlık', 'Mahalle Muhtarı'),
  universiteKulubu('Üniversite Kulübü', 'Kampüs Kulüp Temsilcisi'),
  stkTemsilcisi('STK Temsilcisi', 'Sivil Toplum Temsilcisi');

  const AmbassadorType(this.label, this.roleTitle);

  final String label;
  final String roleTitle;
}

/// Davet koduyla tamamlanan anonim bağış etki kaydı (KVKK uyumlu — PII içermez).
class AmbassadorAnonymousImpact {
  const AmbassadorAnonymousImpact({
    required this.anonymousRefCode,
    required this.bloodGroup,
    required this.units,
    required this.recordedAt,
  });

  final String anonymousRefCode;
  final String bloodGroup;
  final int units;
  final DateTime recordedAt;

  int get livesSaved => units * 3;
}

class AmbassadorProfile {
  const AmbassadorProfile({
    required this.id,
    required this.organizationName,
    required this.representativeMaskedName,
    required this.type,
    required this.city,
    required this.district,
    required this.monthlyTargetUnits,
    required this.collectedUnits,
    required this.inviteCode,
    required this.inviteUrl,
    required this.recentImpacts,
  });

  final String id;
  final String organizationName;
  final String representativeMaskedName;
  final AmbassadorType type;
  final String city;
  final String district;
  final int monthlyTargetUnits;
  final int collectedUnits;
  final String inviteCode;
  final String inviteUrl;
  final List<AmbassadorAnonymousImpact> recentImpacts;

  /// 1 bağış ünitesi = 3 hayat kurtarır standardı.
  int get livesSaved => collectedUnits * 3;

  double get targetProgress => monthlyTargetUnits <= 0
      ? 0.0
      : (collectedUnits / monthlyTargetUnits).clamp(0.0, 1.0);

  int get completionPercent => monthlyTargetUnits <= 0
      ? 0
      : ((collectedUnits / monthlyTargetUnits) * 100).round().clamp(0, 999);

  AmbassadorProfile copyWith({
    String? organizationName,
    String? representativeMaskedName,
    AmbassadorType? type,
    String? city,
    String? district,
    int? monthlyTargetUnits,
    int? collectedUnits,
    String? inviteCode,
    String? inviteUrl,
    List<AmbassadorAnonymousImpact>? recentImpacts,
  }) {
    return AmbassadorProfile(
      id: id,
      organizationName: organizationName ?? this.organizationName,
      representativeMaskedName:
          representativeMaskedName ?? this.representativeMaskedName,
      type: type ?? this.type,
      city: city ?? this.city,
      district: district ?? this.district,
      monthlyTargetUnits: monthlyTargetUnits ?? this.monthlyTargetUnits,
      collectedUnits: collectedUnits ?? this.collectedUnits,
      inviteCode: inviteCode ?? this.inviteCode,
      inviteUrl: inviteUrl ?? this.inviteUrl,
      recentImpacts: recentImpacts ?? this.recentImpacts,
    );
  }
}

class AmbassadorState {
  const AmbassadorState({
    required this.profile,
    this.linkGenerationCount = 1,
    this.lastStatusMessage,
    this.lastError,
  });

  final AmbassadorProfile profile;
  final int linkGenerationCount;
  final String? lastStatusMessage;
  final String? lastError;

  AmbassadorState copyWith({
    AmbassadorProfile? profile,
    int? linkGenerationCount,
    String? lastStatusMessage,
    String? lastError,
    bool clearError = false,
    bool clearStatus = false,
  }) {
    return AmbassadorState(
      profile: profile ?? this.profile,
      linkGenerationCount: linkGenerationCount ?? this.linkGenerationCount,
      lastStatusMessage:
          clearStatus ? null : (lastStatusMessage ?? this.lastStatusMessage),
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
