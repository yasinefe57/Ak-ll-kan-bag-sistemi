enum FamilyRelation {
  spouse('Eş'),
  parent('Anne / Baba'),
  sibling('Kardeş'),
  child('Çocuk'),
  relative('Yakın Çevre');

  const FamilyRelation(this.label);
  final String label;
}

class FamilyMember {
  const FamilyMember({
    required this.id,
    required this.fullName,
    required this.relation,
    required this.bloodGroup,
    required this.medicalNote,
    required this.kvkkConsentGranted,
    required this.consentDate,
  });

  final String id;
  final String fullName;
  final FamilyRelation relation;
  final String bloodGroup;
  final String medicalNote;
  final bool kvkkConsentGranted;
  final DateTime consentDate;
}

class FamilyEmergencyBroadcast {
  const FamilyEmergencyBroadcast({
    required this.id,
    required this.sentAt,
    required this.bloodGroupNeeded,
    required this.locationSummary,
    required this.recipientCount,
    required this.statusLabel,
  });

  final String id;
  final DateTime sentAt;
  final String bloodGroupNeeded;
  final String locationSummary;
  final int recipientCount;
  final String statusLabel;
}
