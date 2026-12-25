import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/campaign_models.dart';
import '../providers/campaigns_provider.dart';
import '../widgets/ambassador_panel.dart';

/// Üniversite & Kurumsal Kampanya Modülü:
/// - Üniversite / Kurum Kodu ile katılım (ITU-2026, ODTU-KAN, THY-GONULLU...)
/// - Kurumlar arası bağış liderlik tablosu
/// - Mobil Kan Otobüsü Talep Et formu (Komuta Merkezi kuyruğuna iletilir)
class CampaignsPage extends ConsumerStatefulWidget {
  const CampaignsPage({super.key});

  @override
  ConsumerState<CampaignsPage> createState() => _CampaignsPageState();
}

class _CampaignsPageState extends ConsumerState<CampaignsPage> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _showAmbassadorTab = false;

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  void _joinGroup([String? presetCode]) {
    final code = presetCode ?? _codeCtrl.text;
    final joined = ref.read(campaignsProvider.notifier).joinByCode(code);
    if (joined == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: AppTheme.primaryRedDark,
          content: Text(
            'Geçersiz kurum kodu. Örnek kodlar: ITU-2026, ODTU-KAN, THY-GONULLU',
          ),
        ),
      );
      return;
    }
    _codeCtrl.text = joined.code;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: AppTheme.successGreen,
        content: Text(
          '${joined.institutionName} (${joined.code}) kampanya grubuna katıldınız!',
        ),
      ),
    );
  }

  Future<void> _openMobileBusRequestSheet() async {
    final formKey = GlobalKey<FormState>();
    final instCtrl = TextEditingController();
    final contactCtrl = TextEditingController();
    final phoneCtrl = TextEditingController();
    final cityCtrl = TextEditingController(text: 'İstanbul');
    final addressCtrl = TextEditingController();
    var estimatedDonors = 80;
    var targetDate = DateTime.now().add(const Duration(days: 7));

    final created = await showModalBottomSheet<MobileBusRequest>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Container(
            key: const Key('mobile_bus_request_sheet'),
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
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
                    const SizedBox(height: 12),
                    const Text(
                      'Mobil Kan Otobüsü Talep Et',
                      style:
                          TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Talebiniz doğrudan Ulusal Komuta Merkezi planlama kuyruğuna iletilir. Yetkili iletişim bilgileri KVKK gereği maskelenir.',
                      style:
                          TextStyle(fontSize: 12, color: AppTheme.slateMuted),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      key: const Key('bus_req_institution_field'),
                      controller: instCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Üniversite / Kurum Adı',
                        hintText: 'Örn. Boğaziçi Üniversitesi Güney Kampüs',
                        prefixIcon: Icon(Icons.apartment_outlined),
                      ),
                      validator: (v) => (v ?? '').trim().length < 3
                          ? 'Kurum adını giriniz.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const Key('bus_req_contact_field'),
                      controller: contactCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kurum Yetkilisi Ad Soyad (Maskelenir)',
                        hintText: 'Örn. Ayşe Demir',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                      validator: (v) => (v ?? '').trim().length < 2
                          ? 'Yetkili adını giriniz.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const Key('bus_req_phone_field'),
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Yetkili Telefon (Maskelenir)',
                        hintText: '0532 000 00 00',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      validator: (v) => (v ?? '').replaceAll(RegExp(r'\D'), '').length < 10
                          ? 'Geçerli telefon numarası giriniz.'
                          : null,
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            key: const Key('bus_req_city_field'),
                            controller: cityCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Şehir',
                              prefixIcon: Icon(Icons.location_city_outlined),
                            ),
                            validator: (v) => (v ?? '').trim().isEmpty
                                ? 'Şehir giriniz.'
                                : null,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final picked = await showDatePicker(
                                context: ctx,
                                initialDate: targetDate,
                                firstDate: DateTime.now(),
                                lastDate: DateTime.now().add(
                                  const Duration(days: 180),
                                ),
                              );
                              if (picked != null) {
                                setModalState(() => targetDate = picked);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 16),
                            label: Text(
                              '${targetDate.day.toString().padLeft(2, '0')}.${targetDate.month.toString().padLeft(2, '0')}.${targetDate.year}',
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      key: const Key('bus_req_address_field'),
                      controller: addressCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Kampüs / Etkinlik Alanı Adresi',
                        hintText: 'Örn. Rektörlük Meydanı, Otobüs Park Alanı',
                        prefixIcon: Icon(Icons.place_outlined),
                      ),
                      validator: (v) => (v ?? '').trim().length < 5
                          ? 'Kampüs / adres bilgisini giriniz.'
                          : null,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Tahmini Bağışçı Sayısı: $estimatedDonors kişi',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    Slider(
                      value: estimatedDonors.toDouble(),
                      min: 20,
                      max: 300,
                      divisions: 28,
                      activeColor: AppTheme.primaryRed,
                      onChanged: (v) =>
                          setModalState(() => estimatedDonors = v.round()),
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton.icon(
                      key: const Key('bus_req_submit_btn'),
                      onPressed: () {
                        if (!formKey.currentState!.validate()) return;
                        final req = ref
                            .read(campaignsProvider.notifier)
                            .submitMobileBusRequest(
                              institutionName: instCtrl.text,
                              contactName: contactCtrl.text,
                              contactPhone: phoneCtrl.text,
                              city: cityCtrl.text,
                              campusAddress: addressCtrl.text,
                              targetDate: targetDate,
                              estimatedDonors: estimatedDonors,
                            );
                        Navigator.of(ctx).pop(req);
                      },
                      icon: const Icon(Icons.directions_bus_outlined),
                      label: const Text('Talebi Komuta Merkezine Gönder'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );

    instCtrl.dispose();
    contactCtrl.dispose();
    phoneCtrl.dispose();
    cityCtrl.dispose();
    addressCtrl.dispose();

    if (created != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppTheme.successGreen,
          content: Text(
            '${created.institutionName} için Mobil Kan Otobüsü talebi Ulusal Komuta Merkezi\'ne iletildi.',
          ),
        ),
      );
    }
  }

  Color _busStatusColor(MobileBusRequestStatus status) {
    switch (status) {
      case MobileBusRequestStatus.pending:
        return AppTheme.warningAmber;
      case MobileBusRequestStatus.approved:
        return const Color(0xFF1D4ED8);
      case MobileBusRequestStatus.planned:
        return AppTheme.successGreen;
      case MobileBusRequestStatus.rejected:
        return AppTheme.primaryRedDark;
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(campaignsProvider);
    final joined = state.joinedGroup;
    final leaderboard = state.leaderboard;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Faz V2-16: Kurumsal Kampanyalar / Gönüllü Kan Elçisi (Lazy-Loaded) Sekme Seçici
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                key: const Key('campaigns_tab_corporate'),
                label: const Text('Kurumsal Kampanyalar'),
                selected: !_showAmbassadorTab,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: !_showAmbassadorTab ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) => setState(() => _showAmbassadorTab = false),
              ),
              ChoiceChip(
                key: const Key('campaigns_tab_ambassador'),
                label: const Text('Gönüllü Kan Elçisi'),
                selected: _showAmbassadorTab,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: _showAmbassadorTab ? Colors.white : AppTheme.darkNavy,
                  fontWeight: FontWeight.w800,
                ),
                onSelected: (_) => setState(() => _showAmbassadorTab = true),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (_showAmbassadorTab)
            const AmbassadorPanel(actorRole: 'donor')
          else ...[
          // Üst Kampanya Hero & Kurum Kodu Girişi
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
                const Row(
                  children: [
                    Icon(Icons.groups_rounded, color: Colors.white, size: 28),
                    SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Üniversite & Kurumsal Kampanyalar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            'Kurum kodunuzla takıma katılın, bağış liderlik tablosunda yerinizi alın.',
                            style: TextStyle(
                              color: Color(0xFFEAD4D9),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        key: const Key('campaign_code_field'),
                        controller: _codeCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          isDense: true,
                          hintText: 'Üniversite / Kurum Kodu (ör. ITU-2026)',
                          prefixIcon: Icon(Icons.qr_code_outlined),
                        ),
                        onSubmitted: (_) => _joinGroup(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      key: const Key('campaign_join_btn'),
                      onPressed: _joinGroup,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppTheme.primaryRed,
                      ),
                      child: const Text('Katıl'),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final code in const ['ITU-2026', 'ODTU-KAN', 'THY-GONULLU'])
                      ActionChip(
                        backgroundColor: const Color(0x26FFFFFF),
                        side: const BorderSide(color: Color(0x55FFFFFF)),
                        label: Text(
                          code,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () => _joinGroup(code),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('open_mobile_bus_request_btn'),
                  onPressed: _openMobileBusRequestSheet,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    side: const BorderSide(color: Color(0xAAFFFFFF)),
                  ),
                  icon: const Icon(Icons.directions_bus_outlined, size: 18),
                  label: const Text('Mobil Kan Otobüsü Talep Et'),
                ),
              ],
            ),
          ),

          if (joined != null) ...[
            const SizedBox(height: 14),
            Card(
              key: const Key('joined_campaign_card'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
                side: const BorderSide(color: AppTheme.successGreen, width: 1.4),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.verified_rounded,
                          color: AppTheme.successGreen,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Aktif Grubunuz: ${joined.institutionName} (${joined.code})',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: joined.progress,
                        minHeight: 8,
                        backgroundColor: const Color(0xFFF1ECEF),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppTheme.successGreen,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${joined.currentUnits} / ${joined.targetUnits} Ünite Hedefi • ${joined.participantCount} Katılımcı Donör',
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.slateMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 18),
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Kurumlar Arası Bağış Liderlik Tablosu',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: const Text('Tümü'),
                selected: state.categoryFilter == null,
                selectedColor: AppTheme.primaryRed,
                labelStyle: TextStyle(
                  color: state.categoryFilter == null
                      ? Colors.white
                      : AppTheme.darkNavy,
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) => ref
                    .read(campaignsProvider.notifier)
                    .setCategoryFilter(null),
              ),
              for (final cat in InstitutionCategory.values)
                ChoiceChip(
                  label: Text(cat.label),
                  selected: state.categoryFilter == cat,
                  selectedColor: AppTheme.primaryRed,
                  labelStyle: TextStyle(
                    color: state.categoryFilter == cat
                        ? Colors.white
                        : AppTheme.darkNavy,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) => ref
                      .read(campaignsProvider.notifier)
                      .setCategoryFilter(cat),
                ),
            ],
          ),
          const SizedBox(height: 10),
          for (var i = 0; i < leaderboard.length; i++) ...[
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 19,
                      backgroundColor: i == 0
                          ? const Color(0xFFFEF3C7)
                          : const Color(0xFFFDECEE),
                      child: Text(
                        '#${i + 1}',
                        style: TextStyle(
                          fontWeight: FontWeight.w900,
                          color: i == 0
                              ? AppTheme.warningAmber
                              : AppTheme.primaryRed,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            leaderboard[i].institutionName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '${leaderboard[i].category.label} • ${leaderboard[i].city} • Kod: ${leaderboard[i].code}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${leaderboard[i].participantCount} Donör • ${leaderboard[i].badgeLabel}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          '${leaderboard[i].currentUnits}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                            color: AppTheme.darkNavy,
                          ),
                        ),
                        const Text(
                          'Ünite',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.slateMuted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],

          const SizedBox(height: 14),
          const Text(
            'Mobil Kan Otobüsü Taleplerim',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          for (final req in state.busRequests)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const Icon(
                  Icons.directions_bus_filled_outlined,
                  color: AppTheme.primaryRed,
                ),
                title: Text(
                  '${req.institutionName} (${req.city})',
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                  ),
                ),
                subtitle: Text(
                  '${req.campusAddress} • ~${req.estimatedDonors} bağışçı • Yetkili: ${req.contactNameMasked}',
                  style: const TextStyle(fontSize: 12),
                ),
                trailing: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _busStatusColor(req.status).withOpacity(0.14),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    req.status.label,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: _busStatusColor(req.status),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
