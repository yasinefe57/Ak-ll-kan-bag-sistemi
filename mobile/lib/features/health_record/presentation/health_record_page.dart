import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/privacy_masker.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/skeleton_widgets.dart';
import '../../auth/providers/auth_provider.dart';
import '../../donor/providers/donor_provider.dart';
import '../../eligibility/models/donation_types.dart';
import '../../eligibility/models/medical_eligibility.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../models/health_record_models.dart';
import '../models/mini_checkup_models.dart';
import '../providers/health_record_provider.dart';
import '../providers/offline_emergency_card_provider.dart';
import '../services/offline_emergency_card_store.dart';
import '../widgets/family_network_tab.dart';
import '../widgets/kvkk_portability_card.dart';
import '../widgets/mini_checkup_card.dart';
import 'offline_emergency_card_page.dart';

/// e-Nabız tarzı kişisel sağlık dosyası:
/// - Son bağış vital ve hemoglobin ölçümleri
/// - Enfeksiyon / seroloji tarama sonuçları
/// - Düzenlenebilir Acil Durum Sağlık Kartı (ICE)
/// - Dijital Bağışçı Takdir Sertifikası ve Tıbbi Rehber
class HealthRecordPage extends ConsumerStatefulWidget {
  const HealthRecordPage({super.key});

  @override
  ConsumerState<HealthRecordPage> createState() => _HealthRecordPageState();
}

class _HealthRecordPageState extends ConsumerState<HealthRecordPage> {
  int _activeTab = 0;

  String _formatDate(DateTime dt) =>
      '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year}';

  String _formatDateTime(DateTime dt) =>
      '${_formatDate(dt)} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';

  OfflineEmergencyCardData _buildOfflineSnapshot(
    WidgetRef ref, {
    EmergencyHealthCard? overrideCard,
  }) {
    final user = ref.read(authProvider).user;
    final donorProfile = ref.read(donorDashboardProvider).profile;
    final screening = ref.read(medicalEligibilityProvider);
    final ice = overrideCard ?? ref.read(healthRecordProvider).emergencyCard;

    final chronicLabels = <String>[
      for (final cond in kChronicConditions)
        if (screening.chronicConditionIds.contains(cond.id)) cond.title,
    ];

    return OfflineEmergencyCardData(
      fullName: user?.fullName ?? donorProfile?.donorName ?? 'Kullanıcı',
      bloodGroup: user?.bloodGroup ?? donorProfile?.bloodGroup ?? '0-',
      rareSubgroupLabel: screening.rareSubgroup.label,
      allergies: ice.allergies,
      chronicConditions: chronicLabels,
      regularMedications: ice.regularMedications,
      emergencyContactName: ice.emergencyContactName,
      emergencyContactPhone: ice.emergencyContactPhone,
      medicalNotes: ice.medicalNotes,
      updatedAt: DateTime.now(),
    );
  }

  void _openOfflineEmergencyCard(BuildContext context, WidgetRef ref) {
    final snapshot = _buildOfflineSnapshot(ref);
    ref.read(offlineEmergencyCardProvider.notifier).saveCard(snapshot);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OfflineEmergencyCardPage(card: snapshot),
      ),
    );
  }

  Future<void> _editEmergencyCard(BuildContext context, WidgetRef ref) async {
    final current = ref.read(healthRecordProvider).emergencyCard;
    final nameCtrl = TextEditingController(text: current.emergencyContactName);
    final phoneCtrl =
        TextEditingController(text: current.emergencyContactPhone);
    final allergyCtrl = TextEditingController(text: current.allergies);
    final medCtrl = TextEditingController(text: current.regularMedications);
    final notesCtrl = TextEditingController(text: current.medicalNotes);

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFD6CDD4),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Acil Durum Sağlık Kartını Düzenle',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Acil bir durumda sağlık ekiplerinin bilmesi gereken temel bilgileri kaydedin.',
                  style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Acil Durumda Aranacak Kişi',
                    hintText: 'Örn. Mehmet Yılmaz (Yakını)',
                    prefixIcon: Icon(Icons.contact_phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Acil İletişim Telefonu',
                    hintText: '05XX XXX XX XX',
                    prefixIcon: Icon(Icons.phone_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: allergyCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Bilinen Alerjiler',
                    prefixIcon: Icon(Icons.warning_amber_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: medCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Düzenli Kullanılan İlaçlar',
                    prefixIcon: Icon(Icons.medication_outlined),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'Ek Sağlık Notu (Opsiyonel)',
                    prefixIcon: Icon(Icons.notes_outlined),
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: () {
                    final updatedIce = EmergencyHealthCard(
                      emergencyContactName: nameCtrl.text.trim(),
                      emergencyContactPhone: phoneCtrl.text.trim(),
                      allergies: allergyCtrl.text.trim().isEmpty
                          ? 'Bilinen alerji yok'
                          : allergyCtrl.text.trim(),
                      regularMedications: medCtrl.text.trim().isEmpty
                          ? 'Düzenli ilaç kullanımı yok'
                          : medCtrl.text.trim(),
                      medicalNotes: notesCtrl.text.trim(),
                    );
                    ref
                        .read(healthRecordProvider.notifier)
                        .updateEmergencyCard(updatedIce);
                    ref.read(offlineEmergencyCardProvider.notifier).saveCard(
                          _buildOfflineSnapshot(ref, overrideCard: updatedIce),
                        );
                    Navigator.of(ctx).pop(true);
                  },
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Acil Sağlık Kartını Kaydet'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    nameCtrl.dispose();
    phoneCtrl.dispose();
    allergyCtrl.dispose();
    medCtrl.dispose();
    notesCtrl.dispose();

    if (saved == true && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text('Acil Durum Sağlık Kartınız güncellendi.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider.select((s) => s.user));
    final donorProfile =
        ref.watch(donorDashboardProvider.select((s) => s.profile));
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();
    final record = ref.watch(healthRecordProvider);
    final savedOfflineCard = ref.watch(offlineEmergencyCardProvider);

    final displayName = user?.fullName ?? donorProfile?.donorName ?? 'Kullanıcı';
    final bloodGroup = user?.bloodGroup ?? donorProfile?.bloodGroup ?? '0-';
    final totalDonations = donorProfile?.totalDonations ?? 0;
    final estimatedLives = totalDonations * 3;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('health_record_main_tab_chip'),
                label: const Text('Sağlık Dosyam'),
                selected: _activeTab == 0,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _activeTab == 0 ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _activeTab = 0),
              ),
              ChoiceChip(
                key: const Key('health_record_family_tab_chip'),
                label: const Text('Aile & Yakın Çevre Kan Ağı'),
                selected: _activeTab == 1,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _activeTab == 1 ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => setState(() => _activeTab = 1),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_activeTab == 1)
            const FamilyNetworkTab()
          else ...[
            // Üst Kişisel Sağlık Dosyası Özet Kartı
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF6B0B1D), Color(0xFF2B040C)],
              ),
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.white,
                      child: Text(
                        bloodGroup,
                        style: const TextStyle(
                          color: AppTheme.primaryRed,
                          fontSize: 19,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            screening.isScreened
                                ? 'Tıbbi Uygunluk: ${eligibility.status.label}'
                                : 'Tıbbi Uygunluk: Tarama Bekleniyor',
                            style: TextStyle(
                              color: eligibility.canDonate
                                  ? const Color(0xFFBBF7D0)
                                  : const Color(0xFFFFB8C2),
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (user?.isEdevletVerified == true) ...[
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0x3315803D),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: const Color(0xFF86EFAC),
                                ),
                              ),
                              child: Text(
                                'e-Devlet / e-Nabız Doğrulandı (${user?.maskedTckn ?? ''})',
                                style: const TextStyle(
                                  color: Color(0xFFDCFCE7),
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _summaryPill(
                        'Toplam Bağış',
                        '$totalDonations Ünite',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryPill(
                        'Umut Olunan Hayat',
                        '$estimatedLives Kişi',
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _summaryPill(
                        'Kronik Engel',
                        screening.chronicConditionIds.isEmpty
                            ? 'Yok'
                            : '${screening.chronicConditionIds.length} Kayıt',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                OutlinedButton.icon(
                  onPressed: () => showPreDonationScreeningSheet(
                    context,
                    ref,
                    actionTitle: 'Tıbbi Uygunluk ve Kronik Hastalık Taraması',
                    confirmLabel: 'Tıbbi Beyanımı Güncelle',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0x88FFFFFF)),
                  ),
                  icon: const Icon(Icons.medical_services_outlined, size: 18),
                  label: const Text('Tıbbi Uygunluk Beyanını Güncelle'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          MiniCheckupCard(
            summary: MiniCheckupSummary.fromVitals(
              hemoglobinGdL: 14.4,
              systolicMmHg: 118,
              diastolicMmHg: 76,
              pulseBpm: 72,
              serologyCleared: record.serologyTests.every((t) => t.isSafe),
            ),
          ),
          const SizedBox(height: 14),
          // Nadir Kan Alt Grubu & TÜRKÖK Kök Hücre Gönüllülüğü
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.star_outline_rounded,
                          color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Nadir Kan Alt Grubu & TÜRKÖK Kök Hücre',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Nadir antijen alt grubunuz varsa acil nadir kan çağrılarında özel öncelik tanımlanır.',
                    style: TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<RareBloodSubgroup>(
                    key: const Key('health_rare_subgroup_dropdown'),
                    value: screening.rareSubgroup,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Nadir Kan Alt Grubu',
                      prefixIcon: Icon(Icons.water_drop_outlined),
                    ),
                    items: [
                      for (final sg in RareBloodSubgroup.values)
                        DropdownMenuItem(value: sg, child: Text(sg.label)),
                    ],
                    onChanged: (sg) {
                      if (sg != null) {
                        ref
                            .read(medicalEligibilityProvider.notifier)
                            .updateRareAndTurkok(rareSubgroup: sg);
                      }
                    },
                  ),
                  if (screening.rareSubgroup.hasPriority) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: Text(
                        'Özel Acil Öncelik Aktif: ${screening.rareSubgroup.label} nadir donör havuzunda kayıtlısınız.',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.warningAmber,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  SwitchListTile(
                    key: const Key('health_turkok_switch'),
                    contentPadding: EdgeInsets.zero,
                    activeColor: AppTheme.primaryRed,
                    title: const Text(
                      'TÜRKÖK Kök Hücre Gönüllü Kaydı',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                    subtitle: const Text(
                      '18–35 yaş arası sağlıklı bireyler için HLA doku tipleme gönüllülüğü',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: screening.turkokRegistered,
                    onChanged: (v) => ref
                        .read(medicalEligibilityProvider.notifier)
                        .updateRareAndTurkok(turkokRegistered: v),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Acil Durum Sağlık Kartı (ICE)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.emergency_outlined,
                        color: AppTheme.primaryRed,
                      ),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'Acil Durum Sağlık Kartı (ICE)',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => _editEmergencyCard(context, ref),
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Düzenle'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _infoLine(
                    Icons.contact_phone_outlined,
                    'Acil Durum Yakını',
                    record.emergencyCard.hasContact
                        ? '${record.emergencyCard.emergencyContactName} (${PrivacyMasker.maskPhone(record.emergencyCard.emergencyContactPhone)})'
                        : 'Henüz eklenmedi — Düzenle ile ekleyebilirsiniz',
                  ),
                  _infoLine(
                    Icons.warning_amber_outlined,
                    'Bilinen Alerjiler',
                    record.emergencyCard.allergies,
                  ),
                  _infoLine(
                    Icons.medication_outlined,
                    'Düzenli İlaçlar',
                    record.emergencyCard.regularMedications,
                  ),
                  if (record.emergencyCard.medicalNotes.isNotEmpty)
                    _infoLine(
                      Icons.notes_outlined,
                      'Sağlık Notu',
                      record.emergencyCard.medicalNotes,
                    ),
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF7F9),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Icon(
                              savedOfflineCard != null
                                  ? Icons.offline_pin
                                  : Icons.cloud_off_outlined,
                              size: 18,
                              color: savedOfflineCard != null
                                  ? AppTheme.successGreen
                                  : AppTheme.slateMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                savedOfflineCard != null
                                    ? 'Çevrimdışı Hazır — İnternet yokken ve giriş ekranından açılabilir.'
                                    : 'Acil kartınızı cihazda çevrimdışı erişim için önbelleğe kaydedin.',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: savedOfflineCard != null
                                      ? AppTheme.successGreen
                                      : AppTheme.slateMuted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ElevatedButton.icon(
                              key: const Key('health_open_offline_qr_card_btn'),
                              onPressed: () =>
                                  _openOfflineEmergencyCard(context, ref),
                              icon: const Icon(Icons.qr_code_2, size: 18),
                              label: const Text('Tam Ekran QR Acil Kartı Aç'),
                            ),
                            OutlinedButton.icon(
                              key: const Key('health_save_offline_card_btn'),
                              onPressed: () {
                                ref
                                    .read(offlineEmergencyCardProvider.notifier)
                                    .saveCard(_buildOfflineSnapshot(ref));
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    backgroundColor: AppTheme.successGreen,
                                    content: Text(
                                      'Acil Sağlık Kartı çevrimdışı erişim için kaydedildi.',
                                    ),
                                  ),
                                );
                              },
                              icon: const Icon(Icons.download_done_outlined,
                                  size: 18),
                              label: const Text('Çevrimdışı Kaydet'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // e-Nabız Tahlil Senkronizasyonu (Simülasyon / Mock)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDECEE),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.sync_rounded,
                          color: AppTheme.primaryRed,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'e-Nabız Tahlil Senkronizasyonu',
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Hemogram (Hb, Htc, Trombosit, Ferritin) ve seroloji kayıtlarını senkronize edin (Simülasyon).',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppTheme.slateMuted,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (record.lastEnabizSyncAt != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      key: const Key('enabiz_last_sync_banner'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFECFDF3),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFF86EFAC)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle_outline_rounded,
                            size: 16,
                            color: AppTheme.successGreen,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              'Son Senkronizasyon: ${_formatDateTime(record.lastEnabizSyncAt!)} • ${record.enabizSyncSource ?? 'e-Nabız (Simülasyon)'}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: AppTheme.successGreen,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (record.isSyncingEnabiz) ...[
                    const SizedBox(height: 10),
                    const LinearProgressIndicator(
                      key: Key('enabiz_sync_progress'),
                      color: AppTheme.primaryRed,
                      backgroundColor: Color(0xFFFDECEE),
                    ),
                  ],
                  const SizedBox(height: 12),
                  ElevatedButton.icon(
                    key: const Key('enabiz_sync_button'),
                    onPressed: record.isSyncingEnabiz
                        ? null
                        : () async {
                            await ref
                                .read(healthRecordProvider.notifier)
                                .syncFromEnabiz();
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  backgroundColor: AppTheme.successGreen,
                                  content: Text(
                                    'e-Nabız (Simülasyon) hemogram ve seroloji tahlilleri güncellendi.',
                                  ),
                                ),
                              );
                            }
                          },
                    icon: Icon(
                      record.isSyncingEnabiz
                          ? Icons.hourglass_top_rounded
                          : Icons.cloud_sync_outlined,
                      size: 18,
                    ),
                    label: Text(
                      record.isSyncingEnabiz
                          ? 'Tahliller Senkronize Ediliyor...'
                          : "e-Nabız'dan Tahlilleri Senkronize Et",
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Son Bağış Vital ve Hemogram Ölçümleri
          const Text(
            'Son Bağış Vital & Hemogram Ölçümleri',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (record.isSyncingEnabiz)
            const Column(
              key: Key('enabiz_vitals_skeleton'),
              children: [
                SkeletonBox(height: 78, borderRadius: 16),
                SizedBox(height: 10),
                SkeletonBox(height: 78, borderRadius: 16),
                SizedBox(height: 10),
                SkeletonBox(height: 78, borderRadius: 16),
              ],
            )
          else
            LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 760 ? 2 : 1;
              final itemWidth = (box.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final vital in record.vitals)
                    SizedBox(
                      width: itemWidth,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFECFDF3),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: const Icon(
                                  Icons.monitor_heart_outlined,
                                  color: AppTheme.successGreen,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      vital.label,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                      ),
                                    ),
                                    Text(
                                      'Referans: ${vital.referenceRange}',
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        color: AppTheme.slateMuted,
                                      ),
                                    ),
                                    Text(
                                      'Ölçüm: ${_formatDate(vital.measuredAt)}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.slateMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Text(
                                    '${vital.value} ${vital.unit}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w900,
                                      fontSize: 15,
                                      color: AppTheme.darkNavy,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFECFDF3),
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: Text(
                                      vital.isNormal ? 'Normal' : 'Kontrol',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.successGreen,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 18),

          // Enfeksiyon & Seroloji Tarama Sonuçları
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.science_outlined, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bağış Sonrası Seroloji & Güvenlik Taramaları',
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  for (final test in record.serologyTests)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.check_circle,
                            color: AppTheme.successGreen,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              test.testName,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                          Text(
                            test.result,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.successGreen,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),

          // Bağış Öncesi ve Sonrası Tıbbi Rehber
          const Text(
            'Klinik Bağış Rehberi',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          const Card(
            child: Column(
              children: [
                ExpansionTile(
                  leading: Icon(
                    Icons.restaurant_outlined,
                    color: AppTheme.primaryRed,
                  ),
                  title: Text(
                    'Bağış Öncesi Hazırlık',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [
                    Text(
                      '• Bağıştan en az 2 saat önce hafif ve yağsız bir öğün tüketin.\n'
                      '• Gün içinde bol su için ve en az 6–8 saat uyumuş olun.\n'
                      '• Son 48 saat içinde alkol veya kan sulandırıcı ilaç kullanmamış olun.',
                    ),
                  ],
                ),
                Divider(height: 1),
                ExpansionTile(
                  leading: Icon(
                    Icons.healing_outlined,
                    color: AppTheme.primaryRed,
                  ),
                  title: Text(
                    'Bağış Sonrası İlk 24 Saat',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                  childrenPadding: EdgeInsets.fromLTRB(16, 0, 16, 14),
                  children: [
                    Text(
                      '• Bağış sonrası en az 15 dakika dinlenme alanında oturun ve sıvı tüketin.\n'
                      '• İlk 4 saat boyunca ağır yük kaldırmayın, bandajı en az 4 saat çıkarmayın.\n'
                      '• İlk 24 saatte bol su için ve yoğun spor aktivitelerinden kaçının.',
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const KvkkPortabilityCard(),
          ],
        ],
      ),
    );
  }

  Widget _summaryPill(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0x1CFFFFFF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0x28FFFFFF)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Color(0xFFEAD4D9),
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _infoLine(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.slateMuted),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.slateMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.darkNavy,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
