/// Kampanya kurumu kategorisi.
enum InstitutionCategory {
  university('Üniversite'),
  corporate('Kurum / Şirket'),
  publicSector('Kamu Kurumu');

  const InstitutionCategory(this.label);
  final String label;
}

/// Üniversite veya kurumsal kan bağışı kampanya grubu.
class CampaignGroup {
  const CampaignGroup({
    required this.id,
    required this.code,
    required this.institutionName,
    required this.category,
    required this.city,
    required this.currentUnits,
    required this.targetUnits,
    required this.participantCount,
    required this.badgeLabel,
  });

  final String id;
  final String code;
  final String institutionName;
  final InstitutionCategory category;
  final String city;
  final int currentUnits;
  final int targetUnits;
  final int participantCount;
  final String badgeLabel;

  double get progress =>
      targetUnits <= 0 ? 0.0 : (currentUnits / targetUnits).clamp(0.0, 1.0);

  CampaignGroup copyWith({
    int? currentUnits,
    int? participantCount,
  }) {
    return CampaignGroup(
      id: id,
      code: code,
      institutionName: institutionName,
      category: category,
      city: city,
      currentUnits: currentUnits ?? this.currentUnits,
      targetUnits: targetUnits,
      participantCount: participantCount ?? this.participantCount,
      badgeLabel: badgeLabel,
    );
  }
}

/// Mobil Kan Otobüsü talep durumu.
enum MobileBusRequestStatus {
  pending('Onay Bekliyor'),
  approved('Onaylandı'),
  planned('Rotaya Planlandı'),
  rejected('Reddedildi');

  const MobileBusRequestStatus(this.label);
  final String label;
}

/// Kurum yetkililerinin gönderdiği Mobil Kan Otobüsü talebi.
/// Yetkili adı ve telefonu KVKK gereği maskelenerek saklanır.
class MobileBusRequest {
  const MobileBusRequest({
    required this.id,
    required this.institutionName,
    required this.contactNameMasked,
    required this.contactPhoneMasked,
    required this.city,
    required this.campusAddress,
    required this.targetDate,
    required this.estimatedDonors,
    required this.status,
    required this.createdAt,
    this.decisionNote,
  });

  final String id;
  final String institutionName;
  final String contactNameMasked;
  final String contactPhoneMasked;
  final String city;
  final String campusAddress;
  final DateTime targetDate;
  final int estimatedDonors;
  final MobileBusRequestStatus status;
  final DateTime createdAt;
  final String? decisionNote;

  MobileBusRequest copyWith({
    MobileBusRequestStatus? status,
    String? decisionNote,
  }) {
    return MobileBusRequest(
      id: id,
      institutionName: institutionName,
      contactNameMasked: contactNameMasked,
      contactPhoneMasked: contactPhoneMasked,
      city: city,
      campusAddress: campusAddress,
      targetDate: targetDate,
      estimatedDonors: estimatedDonors,
      status: status ?? this.status,
      createdAt: createdAt,
      decisionNote: decisionNote ?? this.decisionNote,
    );
  }
}
