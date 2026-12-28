import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'input_sanitizer.dart';
import 'privacy_masker.dart';

/// Güvenlik ve anti-spam süreçlerinde kaydedilen denetim aksiyonları.
enum AuditAction {
  requestSubmittedPending('TALEP_ACILDI_PENDING', 'Talep Onaya Gönderildi'),
  smsOtpVerified('SMS_OTP_DOGRULANDI', '6 Haneli SMS OTP Doğrulandı'),
  requestBlockedAntiSpam('ANTI_SPAM_ENGELI', 'Anti-Spam / Limit Engeli'),
  requestApprovedInstitutional('HASTANE_ONAYI', 'Hastane Onayladı ve Yayınladı'),
  requestRejectedHospital('HASTANE_RETTI', 'Hastane Talebi Reddetti'),
  requestRenewedTtl('TTL_YENILENDI', '24 Saat TTL Yenilendi'),
  requestAutoArchivedTtl('TTL_OTO_ARSIV', '24 Saat TTL Doldu — Otomatik Arşiv'),
  requestReportedSuspicious('SUPHELI_BILDIRIM', 'Şüpheli Talep Bildirildi'),
  requestAutoHiddenSpam('OTO_GIZLENDI_3_RAPOR', '3 Rapor — Otomatik Gizlendi'),
  coldChainBreachAlert(
    'SOGUK_ZINCIR_IHLALI',
    'Soğuk Zincir Sıcaklık İhlali (2–6°C Dışı)',
  ),
  postDonationSideEffectReported(
    'YAN_ETKI_BILDIRIMI',
    'Bağış Sonrası 24s Yan Etki Bildirimi',
  ),
  mobileBusRequested(
    'KAN_OTOBUSU_TALEBI',
    'Kurumsal Mobil Kan Otobüsü Talebi',
  ),
  mobileBusApproved(
    'KAN_OTOBUSU_ONAYLANDI',
    'Mobil Kan Otobüsü Talebi Onaylandı',
  ),
  mobileBusPlanned(
    'KAN_OTOBUSU_PLANLANDI',
    'Mobil Kan Otobüsü Rotaya Planlandı',
  ),
  mobileBusRejected(
    'KAN_OTOBUSU_REDDEDILDI',
    'Mobil Kan Otobüsü Talebi Reddedildi',
  ),
  fefoTransferProposed(
    'FEFO_TRANSFER_ONERILDI',
    'FEFO Acil Transfer / Takas Teklifi',
  ),
  electronicSignatureApplied(
    'E_IMZA_ONAYI',
    '5070 Sayılı Kanun e-İmza Onayı',
  ),
  kvkkDataExported(
    'KVKK_VERI_TASINABILIRLIK',
    'KVKK Veri Taşınabilirliği Dışa Aktarımı',
  ),
  accountFreezeRequested(
    'HESAP_DONDURMA',
    'Hesap Dondurma Talebi',
  ),
  accountDeleteRequested(
    'HESAP_SILME_TALEBI',
    'Hesap ve Veri Silme Talebi',
  ),
  familyNetworkAlertSent(
    'AILE_AGI_ACIL_CAGRI',
    'Aile & Yakın Çevre Kan Ağı Acil Çağrısı',
  ),
  autologousReservationLocked(
    'OTOLOG_REZERVASYON_KILIDI',
    'Otolog Kan Ünitesi Rezervasyon Kilidi',
  ),
  bedsideVerified(
    'HASTA_BASI_DOGRULAMA',
    'Hasta Başı Çift Barkod Doğrulandı',
  ),
  bedsideBlocked(
    'HASTA_BASI_BLOKAJ',
    'Hasta Başı Barkod Uyuşmazlığı — Blokaj',
  ),
  antibodyLockTriggered(
    'ANTIKOR_GUVENLIK_KILIDI',
    'Antikor/Reaksiyon Uyumsuzluğu Kilidi',
  ),
  labLoadBalanced(
    'LAB_YUK_DENGELEME',
    'Bölge Lab NAT/ELISA Yük Dengeleme',
  ),
  churnWinbackScheduled(
    'CHURN_GERI_KAZANIM',
    'Donör Geri Kazanım Bildirimi Planlandı',
  ),
  asosPreAlertDispatched(
    'ASOS_AFAD_ON_HAZIRLIK',
    '112 ASOS / AFAD Ön Hazırlık İstemi İletildi',
  ),
  asosStockReserved(
    'ASOS_STOK_AYRILDI',
    '112 ASOS / AFAD O Rh- Stok Ayrıldı',
  ),
  hemovigilanceReactionReported(
    'HEMOVIJILANS_REAKSIYON',
    'Ulusal Hemovijilans Reaksiyon Bildirimi Oluşturuldu',
  ),
  digitalTwinOrderApproved(
    'DIJITAL_IKIZ_EMIR_ONAYI',
    'Dijital İkiz Otonom Lojistik Emri Onaylandı',
  ),
  genotypicDonorPoolAssigned(
    'GENOTIPIK_DONOR_HAVUZU',
    'Kronik Hasta İçin Genotipik Donör Rezerve Edildi',
  ),
  federatedRoundExecuted(
    'FEDERE_EGITIM_TURU',
    'Federe Öğrenme Eğitim Turu Tamamlandı',
  ),
  rareBloodEscalationSubmitted(
    'NADIR_KAN_ESKALASYON',
    'Bakanlığa Nadir Kan Eskalasyon Bildirimi Gönderildi',
  ),
  rareBloodEscalationForwardedToIrdp(
    'NADIR_KAN_IRDP_YONLENDIRME',
    'Ulusal Stokta Yok — Uluslararası Nadir Kan Ağına Yönlendirildi',
  ),
  irdpCrossBorderRequested(
    'IRDP_NADIR_KAN_TALEBI',
    'IRDP/WHO Sınır Ötesi Nadir Kan Talebi Oluşturuldu',
  ),
  irdpRequestStatusAdvanced(
    'IRDP_SEVK_DURUM_GUNCELLEME',
    'IRDP Sınır Ötesi Talep / Sevk Durumu Güncellendi',
  ),
  irdpAccessDenied(
    'IRDP_YETKISIZ_ERISIM',
    'Yetkisiz Uluslararası Nadir Kan Ağı Erişimi Engellendi',
  ),
  lookbackRecallInitiated(
    'LOOKBACK_RECALL_BASLATILDI',
    'Geriye Dönük Acil Geri Çağırma (Recall) Başlatıldı',
  ),
  lookbackUnitQuarantined(
    'LOOKBACK_KARANTINA_KILIDI',
    'Lookback Ünitesi Karantinaya Alındı',
  ),
  siemSessionQuarantined(
    'SIEM_OTURUM_KARANTINA',
    'SIEM Şüpheli Oturum / IP Karantinaya Alındı',
  ),
  zeroTrustStepUpVerified(
    'ZERO_TRUST_STEP_UP',
    'Zero-Trust Adım-Yükseltme (Step-Up) Doğrulandı',
  ),
  liveShareCardGenerated(
    'CANLI_PAYLASIM_KARTI',
    'Canlı Acil Paylaşım Kartı Üretildi',
  ),
  liveShareAutoClosed(
    'CANLI_PAYLASIM_KAPANDI',
    'Hedef Doldu — Talep Kapandı ve İletişim Gizlendi',
  ),
  surgeryExchangeCodeCreated(
    'AMELIYAT_TAKAS_KODU',
    'Planlı Ameliyat Takas Kodu Üretildi',
  ),
  surgeryExchangeRedeemed(
    'AMELIYAT_TAKAS_ESLESTI',
    'Şehirler Arası Takas Bağışı Kotadan Düşüldü',
  ),
  plateletVigilScheduleCreated(
    'UMUT_NOBETI_TAKVIM',
    'Umut Nöbeti Trombosit Takvimi Açıldı',
  ),
  plateletVigilDayClaimed(
    'UMUT_NOBETI_KATILIM',
    'Umut Nöbeti Günü Seçildi ve Hatırlatma Planlandı',
  ),
  centralSupplyRequested(
    'MERKEZI_TEDARIK_TALEBI',
    'Merkezi Sarf/Kit Tedarik Talebi Oluşturuldu',
  ),
  centralSupplyStatusUpdated(
    'TEDARIK_DURUM_GUNCELLENDI',
    'Merkezi Tedarik Talebi Durumu Güncellendi',
  ),
  iso15189DeviceBlocked(
    'ISO15189_CIHAZ_BLOKAJ',
    'ISO 15189 Kalibrasyon Süresi Geçti — Cihaz Kısıtlandı',
  ),
  iso15189CalibrationRenewed(
    'ISO15189_KALIBRASYON_YENILENDI',
    'ISO 15189 Cihaz Kalibrasyonu Yenilendi',
  ),
  drFailoverDrillExecuted(
    'DR_FAILOVER_TATBIKAT',
    'Aktif-Aktif Veri Merkezi Failover Tatbikatı Tamamlandı',
  ),
  ambassadorInviteGenerated(
    'ELCI_DAVET_KODU',
    'Gönüllü Kan Elçisi Özel Davet Kodu/Linki Üretildi',
  ),
  loyaltyCouponRedeemed(
    'TESVIK_KUPON_TALEBI',
    'Sağlık & Sosyal Teşvik QR Kuponu Talep Edildi',
  ),
  crisisBroadcastSimulated(
    'KRIZ_ILETISIM_YAYIN',
    'Kriz İletişimi & Kamu Spotu Yayın Simülasyonu Başlatıldı',
  ),
  crossBorderBridgeCreated(
    'SINIR_OTESI_KOPRU_KAYDI',
    'Sınır Ötesi Afet ve Kan Köprüsü Talebi/Teklifi Oluşturuldu',
  ),
  crossBorderCustomsAdvanced(
    'SINIR_OTESI_GUMRUK_ADIMI',
    'Sınır Ötesi Gümrük Hızlı Geçiş Evrak Durumu Güncellendi',
  ),
  stockInboundRecorded(
    'STOK_GIRISI_KABUL',
    'Hastane Kan Bankası Kontrollü Stok Girişi (Kabul)',
  ),
  stockOutboundRecorded(
    'STOK_CIKISI_DUSUM',
    'Hastane Kan Bankası Kontrollü Stok Çıkışı (Düşüm)',
  ),
  nationalDispatchOrdered(
    'ULUSAL_SEVKIYAT_EMRI',
    'Ulusal Kriz Masası Bölgeler Arası Sevkiyat Emri',
  ),
  disasterMobilizationTriggered(
    'AFET_KIRMIZI_ALARM_MOBILIZASYON',
    'Afet / Kırmızı Alarm Toplu Çağrı ve Komşu İl Mobilizasyonu',
  );

  const AuditAction(this.code, this.label);

  final String code;
  final String label;
}

/// Değiştirilemez (immutable) denetim günlüğü kaydı.
class AuditLogEntry {
  const AuditLogEntry({
    required this.id,
    required this.timestamp,
    required this.action,
    required this.actorLabel,
    required this.actorRole,
    required this.targetId,
    required this.detail,
  });

  final String id;
  final DateTime timestamp;
  final AuditAction action;
  final String actorLabel;
  final String actorRole;
  final String targetId;
  final String detail;
}

/// Tüm doğrulama, hastane onay/ret, TTL ve şüpheli bildirim aksiyonlarını
/// KVKK maskeli olarak kaydeden Audit Log yöneticisi.
class AuditLogNotifier extends StateNotifier<List<AuditLogEntry>> {
  AuditLogNotifier() : super(const []);

  static const int maxEntries = 500;

  void record({
    required AuditAction action,
    required String actorName,
    required String actorRole,
    required String targetId,
    required String detail,
    DateTime? timestamp,
  }) {
    final now = timestamp ?? DateTime.now();
    final maskedActor = actorRole == 'system'
        ? 'Sistem (Otomatik)'
        : PrivacyMasker.maskName(actorName);
    final safeTarget = InputSanitizer.sanitizeText(targetId, maxLength: 64);
    final safeDetail = InputSanitizer.maskSensitiveInText(
      InputSanitizer.sanitizeText(detail, maxLength: 320),
    );
    final entry = AuditLogEntry(
      id: 'aud-${now.microsecondsSinceEpoch}-${state.length + 1}',
      timestamp: now,
      action: action,
      actorLabel: maskedActor,
      actorRole: actorRole,
      targetId: safeTarget,
      detail: safeDetail,
    );
    final next = [entry, ...state];
    state = next.length > maxEntries ? next.sublist(0, maxEntries) : next;
  }

  void clear() {
    state = const [];
  }
}

final auditLogProvider =
    StateNotifierProvider<AuditLogNotifier, List<AuditLogEntry>>((ref) {
  return AuditLogNotifier();
});
