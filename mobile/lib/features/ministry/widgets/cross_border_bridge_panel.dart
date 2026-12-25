import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../models/cross_border_bridge_models.dart';
import '../services/cross_border_bridge_service.dart';

/// Faz V2-16: Sınır Ötesi Afet ve Kan Köprüsü (Global Dayanışma) Paneli.
/// Yalnızca `ministry` rolüne açık Ulusal Komuta Merkezi içinde lazy-loaded olarak yüklenir.
class CrossBorderBridgePanel extends ConsumerStatefulWidget {
  const CrossBorderBridgePanel({
    super.key,
    required this.actorRole,
    required this.actorName,
  });

  final String actorRole;
  final String actorName;

  @override
  ConsumerState<CrossBorderBridgePanel> createState() =>
      _CrossBorderBridgePanelState();
}

class _CrossBorderBridgePanelState
    extends ConsumerState<CrossBorderBridgePanel> {
  PartnerNetwork _formNetwork = PartnerNetwork.organizationOfTurkicStates;
  BridgeExchangeDirection _formDirection =
      BridgeExchangeDirection.incomingRequest;
  String _formProduct = 'Eritrosit';
  String _formBloodGroup = '0 Rh-';
  String _formTransport = 'Hava Sağlık Koridoru';
  final TextEditingController _countryCtrl =
      TextEditingController(text: 'Azerbaycan');
  final TextEditingController _unitsCtrl = TextEditingController(text: '50');

  bool get _hasAccess => widget.actorRole == 'ministry';

  @override
  void dispose() {
    _countryCtrl.dispose();
    _unitsCtrl.dispose();
    super.dispose();
  }

  Color _customsColor(CustomsClearanceStatus status) {
    switch (status) {
      case CustomsClearanceStatus.preparing:
        return AppTheme.warningAmber;
      case CustomsClearanceStatus.approvedCorridor:
        return const Color(0xFF1D4ED8);
      case CustomsClearanceStatus.borderCleared:
        return AppTheme.successGreen;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_hasAccess) {
      return Container(
        key: const Key('cross_border_rbac_denied'),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFFFEF2F2),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppTheme.primaryRed),
        ),
        child: const Row(
          children: [
            Icon(Icons.lock_outline, color: AppTheme.primaryRedDark),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sınır Ötesi Afet ve Kan Köprüsü yalnızca Bakanlık Komuta Merkezi rolüne açıktır.',
                style: TextStyle(
                  color: AppTheme.primaryRedDark,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final selectedNetwork = ref.watch(
      crossBorderBridgeProvider.select((s) => s.selectedNetwork),
    );
    final filteredStocks = ref.watch(
      crossBorderBridgeProvider.select((s) => s.filteredStocks),
    );
    final transfers = ref.watch(
      crossBorderBridgeProvider.select((s) => s.transfers),
    );
    final statusMsg = ref.watch(
      crossBorderBridgeProvider.select((s) => s.lastStatusMessage),
    );
    final errorMsg = ref.watch(
      crossBorderBridgeProvider.select((s) => s.lastError),
    );

    return Column(
      key: const Key('cross_border_bridge_panel_root'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Başlık ve Partner Ağı Filtresi
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppTheme.primaryRed.withOpacity(0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.public_rounded,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Sınır Ötesi Afet ve Kan Köprüsü',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 2),
                          Text(
                            'Komşu Ülkeler, AB ve TDT ortak stok koordinasyonu, gümrük hızlı geçiş ve soğuk zincir lojistik takibi',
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
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Tüm Ağlar'),
                      selected: selectedNetwork == null,
                      selectedColor: AppTheme.primaryRed,
                      labelStyle: TextStyle(
                        color: selectedNetwork == null
                            ? Colors.white
                            : AppTheme.darkNavy,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                      onSelected: (_) => ref
                          .read(crossBorderBridgeProvider.notifier)
                          .setNetworkFilter(null),
                    ),
                    for (final net in PartnerNetwork.values)
                      ChoiceChip(
                        key: Key('cross_border_net_${net.name}'),
                        label: Text(net.label),
                        selected: selectedNetwork == net,
                        selectedColor: AppTheme.primaryRed,
                        labelStyle: TextStyle(
                          color: selectedNetwork == net
                              ? Colors.white
                              : AppTheme.darkNavy,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        onSelected: (_) => ref
                            .read(crossBorderBridgeProvider.notifier)
                            .setNetworkFilter(net),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Ortak Stok Koordinasyon Kartları
        const Text(
          'Uluslararası Ortak Stok Koordinasyonu',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        for (final partner in filteredStocks)
          Card(
            margin: const EdgeInsets.only(bottom: 8),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        partner.countryName,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1ECEF),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          partner.network.label,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.primaryRedDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 12,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Tam Kan / Eritrosit: ${partner.availableBloodUnits} ünite',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Plazma: ${partner.availablePlasmaUnits} ünite',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${partner.corridorStatus} • Öncelik: ${partner.priorityBloodGroups.join(', ')}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.slateMuted,
                    ),
                  ),
                ],
              ),
            ),
          ),

        const SizedBox(height: 8),
        // Yeni Uluslararası Talep / Teklif Oluşturma Formu
        Card(
          key: const Key('cross_border_form_card'),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Yeni Sınır Ötesi Kan / Plazma Talebi veya Teklifi',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<PartnerNetwork>(
                        key: const Key('cb_network_dropdown'),
                        value: _formNetwork,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Partner Ağı',
                          isDense: true,
                        ),
                        items: [
                          for (final n in PartnerNetwork.values)
                            DropdownMenuItem(
                              value: n,
                              child: Text(
                                n.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _formNetwork = v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 195,
                      child: DropdownButtonFormField<BridgeExchangeDirection>(
                        key: const Key('cb_direction_dropdown'),
                        value: _formDirection,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'İşlem Türü',
                          isDense: true,
                        ),
                        items: [
                          for (final d in BridgeExchangeDirection.values)
                            DropdownMenuItem(
                              value: d,
                              child: Text(
                                d.label,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _formDirection = v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 165,
                      child: TextField(
                        key: const Key('cb_country_input'),
                        controller: _countryCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Partner Ülke',
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 130,
                      child: DropdownButtonFormField<String>(
                        key: const Key('cb_product_dropdown'),
                        value: _formProduct,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Bileşen',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Eritrosit',
                            child: Text(
                              'Eritrosit',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Plazma',
                            child: Text(
                              'Plazma',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Trombosit',
                            child: Text(
                              'Trombosit',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _formProduct = v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 115,
                      child: DropdownButtonFormField<String>(
                        key: const Key('cb_blood_dropdown'),
                        value: _formBloodGroup,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Kan Grubu',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(value: '0 Rh-', child: Text('0 Rh-')),
                          DropdownMenuItem(value: '0 Rh+', child: Text('0 Rh+')),
                          DropdownMenuItem(value: 'A Rh-', child: Text('A Rh-')),
                          DropdownMenuItem(value: 'A Rh+', child: Text('A Rh+')),
                          DropdownMenuItem(value: 'B Rh-', child: Text('B Rh-')),
                          DropdownMenuItem(value: 'AB Rh-', child: Text('AB Rh-')),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _formBloodGroup = v);
                        },
                      ),
                    ),
                    SizedBox(
                      width: 100,
                      child: TextField(
                        key: const Key('cb_units_input'),
                        controller: _unitsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Ünite',
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 210,
                      child: DropdownButtonFormField<String>(
                        value: _formTransport,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'Taşıma Modu',
                          isDense: true,
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'Hava Sağlık Koridoru',
                            child: Text(
                              'Hava Sağlık Koridoru',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'Soğuk Zincir Kara Nakli',
                            child: Text(
                              'Soğuk Zincir Kara Nakli',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                        onChanged: (v) {
                          if (v != null) setState(() => _formTransport = v);
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  key: const Key('cb_create_transfer_btn'),
                  onPressed: () {
                    final units = int.tryParse(_unitsCtrl.text.trim()) ?? 0;
                    ref
                        .read(crossBorderBridgeProvider.notifier)
                        .createBridgeTransfer(
                          actorRole: widget.actorRole,
                          actorName: widget.actorName,
                          network: _formNetwork,
                          partnerCountry: _countryCtrl.text,
                          direction: _formDirection,
                          productType: _formProduct,
                          bloodGroup: _formBloodGroup,
                          units: units,
                          transportMode: _formTransport,
                        );
                  },
                  icon: const Icon(Icons.flight_takeoff_rounded, size: 18),
                  label: const Text('Sınır Ötesi Kayıt Oluştur (Anonim Kodlu)'),
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    errorMsg,
                    style: const TextStyle(
                      color: AppTheme.primaryRedDark,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (statusMsg != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFECFDF3),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBBF7D0)),
                    ),
                    child: Text(
                      statusMsg,
                      style: const TextStyle(
                        color: AppTheme.successGreen,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                const Text(
                  'KVKK: Sınır ötesi paylaşımlarda hasta/donör kimlik verisi aktarılmaz; yalnızca anonim ISBT ünite ve seroloji kodları kullanılır.',
                  style: TextStyle(fontSize: 11.5, color: AppTheme.slateMuted),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),

        // Gümrük Hızlı Geçiş & Soğuk Zincir Lojistik Takip Kartları
        const Text(
          'Aktif Sınır Ötesi Sevkiyatlar, Gümrük & Soğuk Zincir Takibi',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
        ),
        const SizedBox(height: 8),
        for (final t in transfers)
          Card(
            key: Key('cb_transfer_${t.id}'),
            margin: const EdgeInsets.only(bottom: 10),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        '${t.id} • ${t.partnerCountry} (${t.direction.label})',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _customsColor(t.customsStatus).withOpacity(0.12),
                          borderRadius: BorderRadius.circular(99),
                        ),
                        child: Text(
                          t.customsStatus.label,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: _customsColor(t.customsStatus),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${t.units} ünite ${t.bloodGroup} ${t.productType} • Anonim Kod: ${t.anonymousUnitCode}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _telemetryChip(
                        Icons.thermostat_outlined,
                        '${t.coldChainTempC.toStringAsFixed(1)}°C',
                        t.isColdChainSafe
                            ? AppTheme.successGreen
                            : AppTheme.primaryRed,
                      ),
                      _telemetryChip(
                        Icons.local_shipping_outlined,
                        t.transportMode,
                        AppTheme.darkNavy,
                      ),
                      _telemetryChip(
                        Icons.schedule_outlined,
                        'ETA: ${t.etaText}',
                        const Color(0xFF1D4ED8),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Gümrük Hızlı Geçiş Adım Çubuğu
                  LinearProgressIndicator(
                    value: t.customsStatus.step / 3.0,
                    minHeight: 6,
                    backgroundColor: const Color(0xFFF1ECEF),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      _customsColor(t.customsStatus),
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (t.customsStatus != CustomsClearanceStatus.borderCleared)
                    Align(
                      alignment: Alignment.centerRight,
                      child: OutlinedButton.icon(
                        key: Key('cb_advance_customs_${t.id}'),
                        onPressed: () => ref
                            .read(crossBorderBridgeProvider.notifier)
                            .advanceCustomsStatus(
                              actorRole: widget.actorRole,
                              actorName: widget.actorName,
                              transferId: t.id,
                            ),
                        icon: const Icon(Icons.verified_outlined, size: 16),
                        label: Text(
                          'Gümrük Adımını İlerlet → ${t.customsStatus.next.label}',
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _telemetryChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.10),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
