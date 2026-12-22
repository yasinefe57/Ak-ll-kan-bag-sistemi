/// SIEM güvenlik olayı ciddiyet seviyesi.
enum SiemSeverity {
  low('Düşük'),
  medium('Orta'),
  high('Yüksek'),
  critical('Kritik');

  const SiemSeverity(this.label);
  final String label;
}

/// SIEM güvenlik olayı müdahale durumu.
enum SiemEventStatus {
  active('Aktif Tehdit'),
  quarantined('Karantinada / Bloklu'),
  dismissed('Yanlış Pozitif / Kapatıldı');

  const SiemEventStatus(this.label);
  final String label;
}

/// SIEM olay kategorileri.
enum SiemEventCategory {
  bruteForce('Brute-Force / Başarısız Giriş'),
  rbacViolation('Yetkisiz RBAC Erişim Girişimi'),
  apiRateAnomaly('Olağan Dışı API Hız Anomalisi'),
  eSignAnomaly('5070 e-İmza / Token Anomalisi'),
  bulkQueryAnomaly('Mesai Dışı Toplu Protokol Sorgusu');

  const SiemEventCategory(this.label);
  final String label;
}

/// Tekil SIEM güvenlik olayı kaydı (KVKK gereği IP ve aktör maskelidir).
class SiemSecurityEvent {
  const SiemSecurityEvent({
    required this.id,
    required this.category,
    required this.severity,
    required this.status,
    required this.sourceIpMasked,
    required this.actorMasked,
    required this.targetModule,
    required this.summary,
    required this.detectedAt,
  });

  final String id;
  final SiemEventCategory category;
  final SiemSeverity severity;
  final SiemEventStatus status;
  final String sourceIpMasked;
  final String actorMasked;
  final String targetModule;
  final String summary;
  final DateTime detectedAt;

  SiemSecurityEvent copyWith({SiemEventStatus? status}) {
    return SiemSecurityEvent(
      id: id,
      category: category,
      severity: severity,
      status: status ?? this.status,
      sourceIpMasked: sourceIpMasked,
      actorMasked: actorMasked,
      targetModule: targetModule,
      summary: summary,
      detectedAt: detectedAt,
    );
  }
}

/// Zero-Trust En Az Ayrıcalık (Least Privilege) RBAC denetim kuralı.
class ZeroTrustPolicyRule {
  const ZeroTrustPolicyRule({
    required this.roleCode,
    required this.roleLabel,
    required this.allowedScopes,
    required this.restrictedScopes,
    required this.requiresStepUpForCritical,
    required this.sessionTtlMinutes,
    required this.isCompliant,
  });

  final String roleCode;
  final String roleLabel;
  final List<String> allowedScopes;
  final List<String> restrictedScopes;
  final bool requiresStepUpForCritical;
  final int sessionTtlMinutes;
  final bool isCompliant;
}
