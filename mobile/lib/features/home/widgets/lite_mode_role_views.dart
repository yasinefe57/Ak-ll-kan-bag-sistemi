import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/connectivity/lite_offline_queue_provider.dart';
import '../../../core/constants/tr_provinces.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/searchable_province_field.dart';
import '../../auth/models/auth_models.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hospital/models/hospital_models.dart';
import '../../hospital/providers/hospital_provider.dart';
import '../../ministry/models/ministry_models.dart';
import '../../ministry/providers/ministry_provider.dart';

/// Protokol numarasını KVKK uyumlu `PRT-****` formatında maskeler.
String maskProtocolCode(String protocolNo) {
  final clean = protocolNo.trim();
  if (clean.length <= 4) return 'PRT-****';
  final tail = clean.substring(clean.length - 2);
  return 'PRT-****$tail';
}

/// Hastane / Hekim Portalı — Lite / Düşük Veri Modu görünümü.
/// 3 sade sekme: Hızlı Acil İstem, Bekleyen Cross-Match, Çevrimdışı Kuyruk.
class HospitalLiteView extends ConsumerStatefulWidget {
  const HospitalLiteView({
    super.key,
    required this.tabIndex,
    required this.onSyncPressed,
  });

  final int tabIndex;
  final VoidCallback onSyncPressed;

  @override
  ConsumerState<HospitalLiteView> createState() => _HospitalLiteViewState();
}

class _HospitalLiteViewState extends ConsumerState<HospitalLiteView> {
  static const _bloodGroups = ['0-', '0+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'];
  static const _components = ['Eritrosit', 'Trombosit', 'TDP'];
  static const _departments = [
    'Acil Servis',
    'KVC',
    'Hematoloji',
    'Yoğun Bakım',
    'Ameliyathane',
    'Kadın Doğum',
  ];
  static const _urgencies = ['Kritik / Acil', 'Yüksek', 'Rutin'];

  String _bloodGroup = '0-';
  String _component = 'Eritrosit';
  int _units = 2;
  String _department = 'Acil Servis';
  String _urgency = 'Kritik / Acil';
  String? _orderFeedback;
  String? _crossMatchFeedback;

  void _submitQuickOrder() {
    final now = DateTime.now();
    final suffix = (now.millisecondsSinceEpoch % 8999) + 1000;
    final protocol = 'PRT-${now.year}-$suffix';
    final isCritical = _urgency == 'Kritik / Acil';

    final order = ref.read(hospitalPortalProvider.notifier).createVerifiedOrder(
          protocolNo: protocol,
          patientFullName: 'Acil Hasta',
          department: '$_department • $_component',
          bloodGroup: _bloodGroup,
          units: _units,
          isCritical: isCritical,
        );

    final maskedCode = maskProtocolCode(order.protocolNo);
    ref.read(liteOfflineQueueProvider.notifier).enqueue(
          role: AuthRole.hospital,
          actionType: OfflineQueueActionType.bloodOrder,
          title: 'Acil İstem: $_bloodGroup ($_component)',
          detail:
              '$_units Ünite • $_department • $_urgency • $maskedCode (${order.unitBarcode})',
        );

    setState(() {
      _orderFeedback =
          'İstem oluşturuldu ve kuyruğa alındı: $maskedCode • $_bloodGroup $_component ($_units Ünite)';
    });
  }

  void _updateCrossMatch(HospitalBloodOrder order, CrossMatchStatus status) {
    final ok = ref
        .read(hospitalPortalProvider.notifier)
        .updateCrossMatchStatus(order.id, status);
    final masked = maskProtocolCode(order.protocolNo);

    if (!ok) {
      setState(() {
        _crossMatchFeedback =
            '$masked için antikor uyumsuzluğu nedeniyle Transfüzyona Hazır onayı engellendi.';
      });
      return;
    }

    ref.read(liteOfflineQueueProvider.notifier).enqueue(
          role: AuthRole.hospital,
          actionType: OfflineQueueActionType.crossMatch,
          title: 'Cross-Match: ${status.label}',
          detail: '$masked • ${order.bloodGroup} • ${order.unitBarcode}',
        );

    setState(() {
      _crossMatchFeedback =
          '$masked (${order.unitBarcode}) durumu "${status.label}" olarak güncellendi.';
    });
  }

  void _applyESignature(HospitalBloodOrder order) {
    final doctorName =
        ref.read(authProvider).user?.fullName ?? 'Dr. Yetkili Hekim';
    final stamp = ref
        .read(hospitalPortalProvider.notifier)
        .applyElectronicSignature(order.id, doctorName: doctorName);
    final masked = maskProtocolCode(order.protocolNo);

    ref.read(liteOfflineQueueProvider.notifier).enqueue(
          role: AuthRole.hospital,
          actionType: OfflineQueueActionType.eSignature,
          title: 'e-İmza (Simülasyon): $masked',
          detail:
              '${order.bloodGroup} • ${order.unitBarcode} • Seri: ${stamp.certificateSerial}',
        );

    setState(() {
      _crossMatchFeedback =
          '$masked için e-İmza (Simülasyon) uygulandı (Seri: ${stamp.certificateSerial}).';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tabIndex == 0) {
      return _buildQuickOrderForm();
    }
    if (widget.tabIndex == 1) {
      return _buildPendingCrossMatchList();
    }
    return LiteOfflineQueueListView(onSyncPressed: widget.onSyncPressed);
  }

  Widget _buildQuickOrderForm() {
    return Column(
      key: const Key('lite_hospital_quick_order_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Hızlı Acil Kan İstemi (Düşük Veri Formu)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                key: const Key('lite_hospital_blood_group_dd'),
                value: _bloodGroup,
                decoration: const InputDecoration(
                  labelText: 'Kan Grubu',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final g in _bloodGroups)
                    DropdownMenuItem(value: g, child: Text(g)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _bloodGroup = v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: const Key('lite_hospital_component_dd'),
                value: _component,
                decoration: const InputDecoration(
                  labelText: 'Bileşen Türü',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final c in _components)
                    DropdownMenuItem(value: c, child: Text(c)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _component = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                key: const Key('lite_hospital_units_dd'),
                value: _units,
                decoration: const InputDecoration(
                  labelText: 'Ünite Sayısı',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final u in const [1, 2, 3, 4, 5, 6])
                    DropdownMenuItem(value: u, child: Text('$u Ünite')),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _units = v);
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                key: const Key('lite_hospital_urgency_dd'),
                value: _urgency,
                decoration: const InputDecoration(
                  labelText: 'Aciliyet',
                  border: OutlineInputBorder(),
                ),
                items: [
                  for (final u in _urgencies)
                    DropdownMenuItem(value: u, child: Text(u)),
                ],
                onChanged: (v) {
                  if (v != null) setState(() => _urgency = v);
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: const Key('lite_hospital_department_dd'),
          value: _department,
          decoration: const InputDecoration(
            labelText: 'Servis',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final d in _departments)
              DropdownMenuItem(value: d, child: Text(d)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _department = v);
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          key: const Key('lite_hospital_submit_order_btn'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: _submitQuickOrder,
          child: const Text(
            'Tek Tıkla Acil İstem Gönder',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        if (_orderFeedback != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('lite_hospital_order_feedback'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              _orderFeedback!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildPendingCrossMatchList() {
    final orders = ref.watch(hospitalPortalProvider.select((s) => s.orders));
    final pendingOrders = orders
        .where((o) => o.crossMatchStatus != CrossMatchStatus.readyForTransfusion)
        .toList();

    return Column(
      key: const Key('lite_hospital_crossmatch_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Bekleyen Cross-Match İstemleri (Salt Metin)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (_crossMatchFeedback != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFFFFBEB),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppTheme.warningAmber),
            ),
            child: Text(
              _crossMatchFeedback!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
        if (pendingOrders.isEmpty)
          const Text(
            'Bekleyen cross-match istemi bulunmuyor.',
            style: TextStyle(color: AppTheme.slateMuted),
          )
        else
          for (final order in pendingOrders)
            Container(
              key: Key('lite_cm_card_${order.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: order.isCritical
                      ? AppTheme.primaryRed
                      : AppTheme.borderLight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${maskProtocolCode(order.protocolNo)} • [${order.bloodGroup}] • ${order.unitBarcode}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.primaryRed,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${order.department} • ${order.units} Ünite • Durum: ${order.crossMatchStatus.label}',
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (order.hasAntibodyConflict) ...[
                    const SizedBox(height: 4),
                    Text(
                      'ANTİKOR ÇAKIŞMASI: ${order.conflictingAntigens.join(", ")}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: AppTheme.primaryRedDark,
                      ),
                    ),
                  ],
                  if (order.eSignature != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'e-İmza: ${order.eSignature!.signerName} (${order.eSignature!.formattedTimestamp})',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: AppTheme.successGreen,
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      OutlinedButton(
                        key: Key('lite_cm_compatible_${order.id}'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 38),
                          foregroundColor: AppTheme.successGreen,
                          side: const BorderSide(color: AppTheme.successGreen),
                        ),
                        onPressed: () => _updateCrossMatch(
                          order,
                          CrossMatchStatus.compatible,
                        ),
                        child: const Text('Uyumlu'),
                      ),
                      OutlinedButton(
                        key: Key('lite_cm_incompatible_${order.id}'),
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 38),
                          foregroundColor: AppTheme.primaryRed,
                          side: const BorderSide(color: AppTheme.primaryRed),
                        ),
                        onPressed: () => _updateCrossMatch(
                          order,
                          CrossMatchStatus.incompatible,
                        ),
                        child: const Text('Uyumsuz'),
                      ),
                      FilledButton(
                        key: Key('lite_cm_ready_${order.id}'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 38),
                          backgroundColor: AppTheme.darkNavy,
                        ),
                        onPressed: order.canMarkReadyForTransfusion
                            ? () => _updateCrossMatch(
                                  order,
                                  CrossMatchStatus.readyForTransfusion,
                                )
                            : null,
                        child: const Text('Transfüzyona Hazır'),
                      ),
                      FilledButton(
                        key: Key('lite_cm_esign_${order.id}'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 38),
                          backgroundColor: const Color(0xFF4A0B16),
                        ),
                        onPressed: () => _applyESignature(order),
                        child: const Text('e-İmza (Simülasyon)'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
      ],
    );
  }
}

/// Bakanlık / Komuta Portalı — Lite / Düşük Veri Modu görünümü.
/// 3 sade sekme: Kritik Stok Alarmları, Acil Seferberlik / SMS, Hızlı Transfer Onayı.
class MinistryLiteView extends ConsumerStatefulWidget {
  const MinistryLiteView({
    super.key,
    required this.tabIndex,
  });

  final int tabIndex;

  @override
  ConsumerState<MinistryLiteView> createState() => _MinistryLiteViewState();
}

class _MinistryLiteViewState extends ConsumerState<MinistryLiteView> {
  static const _bloodGroups = [
    '0-',
    '0+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
    'Tüm Kritik Gruplar',
  ];

  String _selectedProvince = 'İstanbul';
  String _selectedBloodGroup = '0-';
  String? _smsFeedback;
  String? _transferFeedback;

  void _sendEmergencySms() {
    ref.read(ministryCommandProvider.notifier).sendRegionalAlert(
          _selectedProvince,
          bloodGroup: _selectedBloodGroup,
        );
    ref.read(liteOfflineQueueProvider.notifier).enqueue(
          role: AuthRole.admin,
          actionType: OfflineQueueActionType.regionalAlert,
          title: 'Acil Seferberlik SMS: $_selectedProvince',
          detail: '$_selectedBloodGroup için bölgesel SMS/bildirim çağrısı',
        );
    setState(() {
      _smsFeedback =
          '$_selectedProvince ili ($_selectedBloodGroup) için acil SMS / bildirim seferberliği başlatıldı ve kuyruğa eklendi.';
    });
  }

  void _decideTransfer(
    IntercityTransferRequest transfer,
    IntercityTransferStatus decision,
  ) {
    ref
        .read(ministryCommandProvider.notifier)
        .updateTransferStatus(transfer.id, decision);

    ref.read(liteOfflineQueueProvider.notifier).enqueue(
          role: AuthRole.admin,
          actionType: OfflineQueueActionType.transferDecision,
          title: 'Transfer ${decision.label}: ${transfer.id}',
          detail:
              '${transfer.fromProvince} -> ${transfer.toProvince} • ${transfer.bloodGroup} ${transfer.componentType} (${transfer.units} Ünite)',
        );

    setState(() {
      _transferFeedback =
          '${transfer.id} (${transfer.fromProvince} -> ${transfer.toProvince}) "${decision.label}" olarak işlendi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    if (widget.tabIndex == 0) {
      return _buildCriticalStockTable();
    }
    if (widget.tabIndex == 1) {
      return _buildEmergencySmsForm();
    }
    return _buildTransferApprovalList();
  }

  Widget _buildCriticalStockTable() {
    final provinces = ref.watch(
      ministryCommandProvider.select((s) => s.provinces),
    );
    final criticalProvinces = provinces.where((p) => p.isCritical).toList();

    return Column(
      key: const Key('lite_ministry_alarms_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Kritik Stok Alarmları (Yalnızca Kırmızı Seviye İller)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (criticalProvinces.isEmpty)
          const Text(
            'Şu an kritik seviyede (<= %35) il bulunmuyor.',
            style: TextStyle(color: AppTheme.slateMuted),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.primaryRed),
              borderRadius: BorderRadius.circular(10),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: DataTable(
                headingRowColor: WidgetStateProperty.all(
                  const Color(0xFFFDECEE),
                ),
                columnSpacing: 18,
                columns: const [
                  DataColumn(
                    label: Text(
                      'İl',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Bölge',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Doluluk',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Kritik Kan Grupları',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                  DataColumn(
                    label: Text(
                      'Günlük Bağış',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
                rows: [
                  for (final p in criticalProvinces)
                    DataRow(
                      cells: [
                        DataCell(
                          Text(
                            p.provinceName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryRedDark,
                            ),
                          ),
                        ),
                        DataCell(Text(p.region)),
                        DataCell(
                          Text(
                            '%${p.fillPercent} (KRİTİK)',
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppTheme.primaryRed,
                            ),
                          ),
                        ),
                        DataCell(
                          Text(
                            p.criticalGroups.isEmpty
                                ? '-'
                                : p.criticalGroups.join(', '),
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        DataCell(Text('${p.dailyDonations}')),
                      ],
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildEmergencySmsForm() {
    final currentProvince = kTrProvincesWithNational.contains(_selectedProvince)
        ? _selectedProvince
        : 'İstanbul';
    final estimatedReach = estimateSmsReachForProvince(currentProvince);

    return Column(
      key: const Key('lite_ministry_sms_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Acil Seferberlik / Bölgesel SMS Çağrısı',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 10),
        SearchableProvinceField(
          key: const Key('lite_ministry_province_dd'),
          value: currentProvince,
          labelText: 'Hedef İl (81 İl + Ulusal)',
          includeNationalOption: true,
          onChanged: (v) => setState(() => _selectedProvince = v),
        ),
        const SizedBox(height: 6),
        Text(
          'Tahmini SMS erişimi: ~$estimatedReach uyumlu bağışçı',
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppTheme.slateMuted,
          ),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          key: const Key('lite_ministry_blood_group_dd'),
          value: _selectedBloodGroup,
          decoration: const InputDecoration(
            labelText: 'Kan Grubu',
            border: OutlineInputBorder(),
          ),
          items: [
            for (final g in _bloodGroups)
              DropdownMenuItem(value: g, child: Text(g)),
          ],
          onChanged: (v) {
            if (v != null) setState(() => _selectedBloodGroup = v);
          },
        ),
        const SizedBox(height: 12),
        ElevatedButton(
          key: const Key('lite_ministry_send_sms_btn'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppTheme.primaryRed,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 48),
          ),
          onPressed: _sendEmergencySms,
          child: const Text(
            'Tek Tıkla Bölgesel Acil SMS / Bildirim Gönder',
            style: TextStyle(fontWeight: FontWeight.w800),
          ),
        ),
        if (_smsFeedback != null) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('lite_ministry_sms_feedback'),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              _smsFeedback!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTransferApprovalList() {
    final transfers = ref.watch(
      ministryCommandProvider.select((s) => s.intercityTransfers),
    );

    return Column(
      key: const Key('lite_ministry_transfers_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Hızlı Şehirlerarası Kan Transfer Onayı',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (_transferFeedback != null)
          Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF3),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              _transferFeedback!,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppTheme.darkNavy,
              ),
            ),
          ),
        if (transfers.isEmpty)
          const Text(
            'Bekleyen şehirlerarası transfer talebi bulunmuyor.',
            style: TextStyle(color: AppTheme.slateMuted),
          )
        else
          for (final t in transfers)
            Container(
              key: Key('lite_transfer_card_${t.id}'),
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(
                  color: t.status == IntercityTransferStatus.pending
                      ? AppTheme.primaryRed
                      : AppTheme.borderLight,
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${t.id} • ${t.fromProvince} → ${t.toProvince}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '[${t.bloodGroup}] ${t.componentType} • ${t.units} Ünite • Öncelik: ${t.priority} • Durum: ${t.status.label}',
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  if (t.status == IntercityTransferStatus.pending) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton(
                          key: Key('lite_transfer_approve_${t.id}'),
                          style: FilledButton.styleFrom(
                            backgroundColor: AppTheme.successGreen,
                            minimumSize: const Size(96, 40),
                          ),
                          onPressed: () => _decideTransfer(
                            t,
                            IntercityTransferStatus.approved,
                          ),
                          child: const Text('Onayla'),
                        ),
                        OutlinedButton(
                          key: Key('lite_transfer_reject_${t.id}'),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppTheme.primaryRed,
                            side: const BorderSide(color: AppTheme.primaryRed),
                            minimumSize: const Size(96, 40),
                          ),
                          onPressed: () => _decideTransfer(
                            t,
                            IntercityTransferStatus.rejected,
                          ),
                          child: const Text('Reddet'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
      ],
    );
  }
}

/// Çevrimdışı kuyrukta bekleyen işlemlerin salt metin listesi.
class LiteOfflineQueueListView extends ConsumerWidget {
  const LiteOfflineQueueListView({
    super.key,
    required this.onSyncPressed,
  });

  final VoidCallback onSyncPressed;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(liteOfflineQueueProvider.select((s) => s.items));

    return Column(
      key: const Key('lite_offline_queue_view'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Çevrimdışı Kuyruk (Yerel Depo / localStorage)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border.all(color: AppTheme.borderLight),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Kuyrukta senkronizasyon bekleyen işlem bulunmuyor. Lite Modda yaptığınız istem, onay ve randevular burada birikir.',
              style: TextStyle(color: AppTheme.slateMuted, fontSize: 12.5),
            ),
          )
        else ...[
          ElevatedButton(
            key: const Key('lite_queue_tab_sync_btn'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4A0B16),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 44),
            ),
            onPressed: onSyncPressed,
            child: Text(
              'Bekleyen ${items.length} İşlemi Şimdi Senkronize Et',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          for (final item in items)
            Container(
              key: Key('lite_queue_item_${item.id}'),
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: AppTheme.borderLight),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '[${item.actionType.label}] ${item.title}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      color: AppTheme.darkNavy,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.detail,
                    style: const TextStyle(fontSize: 12.5),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Saat: ${item.formattedTime} • Durum: Senkronizasyon Bekliyor',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: AppTheme.warningAmber,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ],
    );
  }
}
