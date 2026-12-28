import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../donor/providers/donor_provider.dart';
import '../../eligibility/providers/eligibility_provider.dart';
import '../../eligibility/widgets/pre_donation_screening_sheet.dart';
import '../models/blood_bank_models.dart';
import '../providers/blood_bank_provider.dart';
import '../widgets/appointment_prep_card.dart';

/// Bağış Rehberi & İhtiyaç Durumu sayfası (Yalnızca Bağışçı / Vatandaş Portalı).
/// Operasyonel yüzde, tükenme projeksiyonu ve ağır grafik bileşenleri içermez;
/// yalnızca bağışçıya yönelik halka açık ihtiyaç durumu ve bağış rehberi sunar.
class DonorGuidePage extends ConsumerStatefulWidget {
  const DonorGuidePage({
    super.key,
    required this.onShowCenters,
    required this.onStartEmergencyRequest,
    this.onShowEmergencyRequests,
  });

  final VoidCallback onShowCenters;
  final VoidCallback onStartEmergencyRequest;
  final VoidCallback? onShowEmergencyRequests;

  @override
  ConsumerState<DonorGuidePage> createState() => _DonorGuidePageState();
}

class _DonorGuidePageState extends ConsumerState<DonorGuidePage> {
  String _selectedBloodGroup = '0-';

  Color _needColor(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return AppTheme.primaryRed;
      case BloodStockLevel.low:
        return AppTheme.warningAmber;
      case BloodStockLevel.sufficient:
        return AppTheme.successGreen;
    }
  }

  String _publicNeedLabel(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return 'Acil İhtiyaç';
      case BloodStockLevel.low:
        return 'Düşük';
      case BloodStockLevel.sufficient:
        return 'Normal';
    }
  }

  String _publicNeedSubtitle(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return 'Bağışınız hayat kurtarabilir';
      case BloodStockLevel.low:
        return 'Düzenli bağış desteği gerekiyor';
      case BloodStockLevel.sufficient:
        return 'Planlı randevu ile destek olabilirsiniz';
    }
  }

  IconData _needIcon(BloodStockLevel level) {
    switch (level) {
      case BloodStockLevel.critical:
        return Icons.priority_high_rounded;
      case BloodStockLevel.low:
        return Icons.trending_down_rounded;
      case BloodStockLevel.sufficient:
        return Icons.check_circle_outline_rounded;
    }
  }

  String _normalizeBloodGroup(String? raw) {
    if (raw == null || raw.trim().isEmpty) return '';
    final upper = raw.trim().toUpperCase();
    return upper.startsWith('O') ? '0${upper.substring(1)}' : upper;
  }

  bool _isRbcCompatible(String donorGroup, String targetGroup) {
    if (donorGroup.isEmpty || donorGroup == targetGroup) return false;
    final info = BloodCompatibilityInfo.table[donorGroup];
    if (info == null) return false;
    return info.canDonateTo.contains(targetGroup);
  }

  Future<void> _shareBloodGroupNeed(BloodStockItem stock) async {
    setState(() => _selectedBloodGroup = stock.bloodGroup);
    final statusLabel = _publicNeedLabel(stock.level);
    final shareText =
        '${stock.bloodGroup} kan grubu için güncel ihtiyaç durumu: $statusLabel. '
        'Yakınlarınıza duyurarak kan bağışına destek olabilirsiniz.';
    await Clipboard.setData(ClipboardData(text: shareText));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.darkNavy,
        content: Text(
          '${stock.bloodGroup} kan grubu paylaşım mesajı kopyalandı. Çevrenizle paylaşabilirsiniz.',
        ),
      ),
    );
  }

  void _onBloodGroupCardTap(BloodStockItem stock, bool isUserGroup) {
    setState(() => _selectedBloodGroup = stock.bloodGroup);

    final color = _needColor(stock.level);
    final statusLabel = _publicNeedLabel(stock.level);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: color.withOpacity(0.12),
                    child: Text(
                      stock.bloodGroup,
                      style: TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        color: color,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(
                              '${stock.bloodGroup} Kan Grubu',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: AppTheme.darkNavy,
                              ),
                            ),
                            if (isUserGroup) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.primaryRed.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  'Sizin Grubunuz',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppTheme.primaryRed,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'İhtiyaç Durumu: $statusLabel',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                _publicNeedSubtitle(stock.level),
                style: const TextStyle(
                  fontSize: 13,
                  color: AppTheme.slateMuted,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                key: Key('blood_need_sheet_requests_${stock.bloodGroup}'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  (widget.onShowEmergencyRequests ??
                          widget.onStartEmergencyRequest)
                      .call();
                },
                icon: const Icon(Icons.emergency_outlined, size: 18),
                label: Text('${stock.bloodGroup} Acil Taleplerini Gör'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: Key('blood_need_sheet_centers_${stock.bloodGroup}'),
                onPressed: () {
                  Navigator.of(ctx).pop();
                  widget.onShowCenters();
                },
                icon: const Icon(Icons.event_available_outlined, size: 18),
                label: const Text('Bağış Randevusu Al (Kan Merkezleri)'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final stocks = ref.watch(bloodBankProvider.select((s) => s.stocks));
    final activeAppointments = ref.watch(
      bloodBankProvider.select((s) => s.activeAppointments),
    );
    final authBloodGroup = ref.watch(
      authProvider.select((s) => s.user?.bloodGroup),
    );
    final donorBloodGroup = ref.watch(
      donorDashboardProvider.select((s) => s.profile?.bloodGroup),
    );
    final userBloodGroup = _normalizeBloodGroup(
      authBloodGroup ?? donorBloodGroup,
    );
    final screening = ref.watch(medicalEligibilityProvider);
    final eligibility = screening.evaluate();
    final compat = BloodCompatibilityInfo.table[_selectedBloodGroup]!;
    final urgentCount =
        stocks.where((s) => s.level == BloodStockLevel.critical).length;

    return SingleChildScrollView(
      key: const Key('donor_guide_page'),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Sade üst bilgilendirme başlığı
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF8E0E24), Color(0xFF420612)],
              ),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0x33FF4D64),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.volunteer_activism_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Bağış Rehberi & İhtiyaç Durumu',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            urgentCount > 0
                                ? '$urgentCount kan grubunda acil bağış ihtiyacı bulunuyor'
                                : 'Güncel kan grubu ihtiyaç durumu ve bağışçı rehberi',
                            style: const TextStyle(
                              color: Color(0xFFFFD6DC),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 8,
                  children: [
                    ElevatedButton.icon(
                      onPressed: widget.onShowCenters,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryRed,
                      ),
                      icon: const Icon(Icons.event_available, size: 18),
                      label: const Text('Bağış Randevusu Al'),
                    ),
                    OutlinedButton.icon(
                      onPressed: widget.onShowEmergencyRequests ??
                          widget.onStartEmergencyRequest,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Color(0x88FFFFFF)),
                      ),
                      icon: const Icon(Icons.emergency_share, size: 18),
                      label: const Text('Acil Talepleri Gör'),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Halka Açık İhtiyaç Durumu (8 Kan Grubu — Yüzde ve Grafik Olmadan)
          const Text(
            'Halka Açık İhtiyaç Durumu',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Kendi kan grubunuz için hemen randevu alabilir, diğer kan gruplarını çevrenizle paylaşabilirsiniz.',
            style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
          ),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final cols = box.maxWidth >= 900 ? 4 : 2;
              final itemWidth = (box.maxWidth - (cols - 1) * 10) / cols;
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final stock in stocks) ...[
                    Builder(
                      builder: (context) {
                        final isUserGroup = userBloodGroup.isNotEmpty &&
                            userBloodGroup == stock.bloodGroup;
                        final isRbcCompat = _isRbcCompatible(
                          userBloodGroup,
                          stock.bloodGroup,
                        );
                        return _PublicBloodNeedCard(
                          key: Key('public_need_card_${stock.bloodGroup}'),
                          width: itemWidth,
                          bloodGroup: stock.bloodGroup,
                          statusLabel: _publicNeedLabel(stock.level),
                          subtitle: isUserGroup
                              ? 'Bağışınız hayat kurtarabilir'
                              : 'Bu kan grubundaki yakınlarınıza duyurabilirsiniz',
                          accentColor: _needColor(stock.level),
                          statusIcon: _needIcon(stock.level),
                          isUserBloodGroup: isUserGroup,
                          isRbcCompatible: isRbcCompat,
                          onTap: () {
                            if (isUserGroup) {
                              _onBloodGroupCardTap(stock, true);
                            } else {
                              _shareBloodGroupNeed(stock);
                            }
                          },
                        );
                      },
                    ),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 24),

          // Bağışçı Rehberi Başlığı
          const Text(
            'Bağışçı Rehberi',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w800,
              color: AppTheme.darkNavy,
            ),
          ),
          const SizedBox(height: 10),

          // 1. Kan Grubu Uyumluluk Tablosu / Hesaplayıcı
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(Icons.biotech_outlined, color: AppTheme.primaryRed),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kan Grubu Uyumluluk Tablosu',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Eritrosit (tam kan) uyumluluğunu görmek için bir kan grubu seçin:',
                    style: TextStyle(fontSize: 12.5, color: AppTheme.slateMuted),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final bg in BloodCompatibilityInfo.table.keys)
                        ChoiceChip(
                          label: Text(bg),
                          selected: _selectedBloodGroup == bg,
                          selectedColor: AppTheme.primaryRed,
                          labelStyle: TextStyle(
                            color: _selectedBloodGroup == bg
                                ? Colors.white
                                : AppTheme.darkNavy,
                            fontWeight: FontWeight.w800,
                          ),
                          onSelected: (_) =>
                              setState(() => _selectedBloodGroup = bg),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _compatRow(
                    'Kimlere Kan Verebilir?',
                    compat.canDonateTo,
                    AppTheme.primaryRed,
                  ),
                  const SizedBox(height: 10),
                  _compatRow(
                    'Kimlerden Kan Alabilir?',
                    compat.canReceiveFrom,
                    AppTheme.darkNavy,
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFAF8FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppTheme.borderLight),
                    ),
                    child: Text(
                      compat.clinicalNote,
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: AppTheme.slateMuted,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 2. Kimler Kan Verebilir? + Kişisel Tıbbi Uygunluk Taraması
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.verified_user_outlined,
                        color: AppTheme.primaryRed,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Kimler Kan Verebilir?',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const _GuideBullet(
                    icon: Icons.cake_outlined,
                    text:
                        '18 – 65 yaş aralığındaki sağlıklı bireyler (ilk kez bağış için üst sınır 60 yaştır).',
                  ),
                  const _GuideBullet(
                    icon: Icons.monitor_weight_outlined,
                    text: 'Vücut ağırlığı en az 50 kg olan kişiler.',
                  ),
                  const _GuideBullet(
                    icon: Icons.event_repeat_outlined,
                    text:
                        'Tam kan bağışı aralığı erkeklerde 3 ayda bir, kadınlarda 4 ayda birdir.',
                  ),
                  const _GuideBullet(
                    icon: Icons.health_and_safety_outlined,
                    text:
                        'Aktif enfeksiyon, bulaşıcı hastalık veya bağışa engel kronik rahatsızlığı bulunmayanlar.',
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (eligibility.canDonate
                              ? AppTheme.successGreen
                              : AppTheme.primaryRedDark)
                          .withOpacity(0.07),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: (eligibility.canDonate
                                ? AppTheme.successGreen
                                : AppTheme.primaryRedDark)
                            .withOpacity(0.25),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Tıbbi Uygunluk Durumunuz: ${screening.isScreened ? eligibility.status.label : "Tarama Bekleniyor"}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          screening.isScreened
                              ? (eligibility.canDonate
                                  ? 'Temel kriter ve kronik hastalık taramanız tamamlandı. Bağış yapmaya uygunsunuz.'
                                  : eligibility.reasons.join(' '))
                              : 'Bağış öncesinde yaş, kilo ve sağlık kriterlerinizi hızlıca kontrol edebilirsiniz.',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: () => showPreDonationScreeningSheet(
                      context,
                      ref,
                      actionTitle: 'Tıbbi Uygunluk Taramasını Güncelle',
                      confirmLabel: 'Tıbbi Beyanımı Kaydet',
                    ),
                    icon: const Icon(Icons.medical_information_outlined),
                    label: Text(
                      screening.isScreened
                          ? 'Tıbbi Taramayı Güncelle'
                          : 'Tıbbi Uygunluk Testini Başlat',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // 3. Bağış Öncesi & Sonrası Dikkat Edilmesi Gerekenler
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LayoutBuilder(
                builder: (context, box) {
                  final wide = box.maxWidth >= 640;
                  const beforeCol = _PrepRulesColumn(
                    title: 'Bağış Öncesi Dikkat Edilecekler',
                    icon: Icons.wb_sunny_outlined,
                    accent: AppTheme.primaryRed,
                    rules: [
                      'Bağışa mutlaka tok karnına ve dinlenmiş olarak gelin.',
                      'Son 24 saatte bol su tüketin; aşırı yağlı yiyeceklerden kaçının.',
                      'Bağıştan önceki 24 saat içinde alkol tüketmeyin.',
                      'T.C. Kimlik Kartı veya resmî kimlik belgenizi yanınızda bulundurun.',
                    ],
                  );
                  const afterCol = _PrepRulesColumn(
                    title: 'Bağış Sonrası Dikkat Edilecekler',
                    icon: Icons.favorite_outline_rounded,
                    accent: AppTheme.successGreen,
                    rules: [
                      'Bağış sonrası en az 15 dakika dinlenin ve sunulan sıvı/ikramı tüketin.',
                      'Gün boyu bol su için; bandajı en az 4 saat çıkarmayın.',
                      'İlk 4 saat sigara kullanmayın ve aynı gün ağır egzersiz yapmayın.',
                      'Baş dönmesi hissederseniz hemen oturup uzanın ve sağlık ekibine bilgi verin.',
                    ],
                  );

                  if (wide) {
                    return const Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: beforeCol),
                        SizedBox(width: 20),
                        Expanded(child: afterCol),
                      ],
                    );
                  }
                  return const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      beforeCol,
                      Divider(height: 24),
                      afterCol,
                    ],
                  );
                },
              ),
            ),
          ),

          // Aktif Randevularım
          if (activeAppointments.isNotEmpty) ...[
            const SizedBox(height: 20),
            const Text(
              'Aktif Bağış Randevularım',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            for (final apt in activeAppointments)
              AppointmentPrepCard(appointment: apt),
          ],
        ],
      ),
    );
  }

  Widget _compatRow(String label, List<String> groups, Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final g in groups)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: accent.withOpacity(0.3)),
                ),
                child: Text(
                  g,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 12.5,
                    color: accent,
                  ),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _PublicBloodNeedCard extends StatelessWidget {
  const _PublicBloodNeedCard({
    super.key,
    required this.width,
    required this.bloodGroup,
    required this.statusLabel,
    required this.subtitle,
    required this.accentColor,
    required this.statusIcon,
    required this.isUserBloodGroup,
    required this.isRbcCompatible,
    required this.onTap,
  });

  final double width;
  final String bloodGroup;
  final String statusLabel;
  final String subtitle;
  final Color accentColor;
  final IconData statusIcon;
  final bool isUserBloodGroup;
  final bool isRbcCompatible;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: Card(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: isUserBloodGroup
                ? AppTheme.primaryRed
                : accentColor.withOpacity(0.28),
            width: isUserBloodGroup ? 1.8 : 1.0,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: AppSpacing.minTouchTarget * 2,
            ),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 20,
                        backgroundColor: accentColor.withOpacity(0.12),
                        child: Text(
                          bloodGroup,
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                            color: accentColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: accentColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(statusIcon, size: 13, color: accentColor),
                            const SizedBox(width: 4),
                            Text(
                              statusLabel,
                              style: TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 11.5,
                                color: accentColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (isUserBloodGroup)
                    const Padding(
                      padding: EdgeInsets.only(bottom: 4),
                      child: Text(
                        'Sizin Kan Grubunuz',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryRed,
                        ),
                      ),
                    )
                  else if (isRbcCompatible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Container(
                        key: Key('rbc_compatible_badge_$bloodGroup'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.darkNavy.withOpacity(0.07),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Text(
                          'Eritrosit Uyumlu',
                          style: TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ),
                    ),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (isUserBloodGroup)
                    Row(
                      key: Key('own_group_book_action_$bloodGroup'),
                      children: [
                        Text(
                          'Hemen Randevu Al',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: accentColor,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: 14,
                          color: accentColor,
                        ),
                      ],
                    )
                  else
                    Row(
                      key: Key('other_group_share_action_$bloodGroup'),
                      children: const [
                        Icon(
                          Icons.share_outlined,
                          size: 14,
                          color: AppTheme.darkNavy,
                        ),
                        SizedBox(width: 5),
                        Text(
                          'Çevrenle Paylaş',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuideBullet extends StatelessWidget {
  const _GuideBullet({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: AppTheme.primaryRed),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 13,
                color: AppTheme.darkNavy,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PrepRulesColumn extends StatelessWidget {
  const _PrepRulesColumn({
    required this.title,
    required this.icon,
    required this.accent,
    required this.rules,
  });

  final String title;
  final IconData icon;
  final Color accent;
  final List<String> rules;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: accent),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.darkNavy,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final rule in rules)
          Padding(
            padding: const EdgeInsets.only(bottom: 7),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Icon(Icons.circle, size: 6, color: accent),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    rule,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.slateMuted,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
