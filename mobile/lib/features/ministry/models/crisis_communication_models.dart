/// Faz V2-16: Bakanlık Kriz İletişimi & Kamu Spotu Merkezi modelleri.
enum CrisisUrgencyLevel {
  criticalStock('Kritik Stok', 320000),
  disasterAlert('Afet Alarmı', 850000),
  regionalCall('Bölgesel Çağrı', 145000);

  const CrisisUrgencyLevel(this.label, this.baseEstimatedReach);

  final String label;
  final int baseEstimatedReach;
}

class CrisisBroadcastDraft {
  const CrisisBroadcastDraft({
    required this.province,
    required this.bloodGroup,
    required this.urgency,
    required this.smsText,
    required this.socialMediaText,
    required this.pressReleaseText,
  });

  final String province;
  final String bloodGroup;
  final CrisisUrgencyLevel urgency;
  final String smsText;
  final String socialMediaText;
  final String pressReleaseText;

  CrisisBroadcastDraft copyWith({
    String? province,
    String? bloodGroup,
    CrisisUrgencyLevel? urgency,
    String? smsText,
    String? socialMediaText,
    String? pressReleaseText,
  }) {
    return CrisisBroadcastDraft(
      province: province ?? this.province,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      urgency: urgency ?? this.urgency,
      smsText: smsText ?? this.smsText,
      socialMediaText: socialMediaText ?? this.socialMediaText,
      pressReleaseText: pressReleaseText ?? this.pressReleaseText,
    );
  }
}

class CrisisBroadcastRecord {
  const CrisisBroadcastRecord({
    required this.id,
    required this.province,
    required this.bloodGroup,
    required this.urgency,
    required this.estimatedReach,
    required this.dispatchedAt,
    required this.smsText,
    required this.socialMediaText,
    required this.pressReleaseText,
  });

  final String id;
  final String province;
  final String bloodGroup;
  final CrisisUrgencyLevel urgency;
  final int estimatedReach;
  final DateTime dispatchedAt;
  final String smsText;
  final String socialMediaText;
  final String pressReleaseText;
}

class CrisisCommunicationState {
  const CrisisCommunicationState({
    required this.selectedProvince,
    required this.selectedBloodGroup,
    required this.selectedUrgency,
    required this.draft,
    required this.history,
    this.lastStatusMessage,
    this.lastError,
  });

  final String selectedProvince;
  final String selectedBloodGroup;
  final CrisisUrgencyLevel selectedUrgency;
  final CrisisBroadcastDraft draft;
  final List<CrisisBroadcastRecord> history;
  final String? lastStatusMessage;
  final String? lastError;

  CrisisCommunicationState copyWith({
    String? selectedProvince,
    String? selectedBloodGroup,
    CrisisUrgencyLevel? selectedUrgency,
    CrisisBroadcastDraft? draft,
    List<CrisisBroadcastRecord>? history,
    String? lastStatusMessage,
    String? lastError,
    bool clearError = false,
  }) {
    return CrisisCommunicationState(
      selectedProvince: selectedProvince ?? this.selectedProvince,
      selectedBloodGroup: selectedBloodGroup ?? this.selectedBloodGroup,
      selectedUrgency: selectedUrgency ?? this.selectedUrgency,
      draft: draft ?? this.draft,
      history: history ?? this.history,
      lastStatusMessage: lastStatusMessage ?? this.lastStatusMessage,
      lastError: clearError ? null : (lastError ?? this.lastError),
    );
  }
}
