import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/providers/auth_provider.dart';
import '../../hemovigilance/services/isbt128_service.dart';
import '../models/hospital_models.dart';
import '../providers/hospital_provider.dart';

/// Kontrollü Kan Bankası Stok Hareketi (Kabul / Düşüm) modalını açar.
/// Rastgele stok artırma/azaltma yerine ISBT 128 DIN barkod, kaynak/gerekçe
/// ve zorunlu belge doğrulamasıyla işlem kaydı oluşturur.
Future<HospitalStockMovementLog?> showHospitalStockMovementModal(
  BuildContext context, {
  String? initialBloodGroup,
}) {
  return showModalBottomSheet<HospitalStockMovementLog>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _HospitalStockMovementSheet(
      initialBloodGroup: initialBloodGroup,
    ),
  );
}

class _HospitalStockMovementSheet extends ConsumerStatefulWidget {
  const _HospitalStockMovementSheet({this.initialBloodGroup});

  final String? initialBloodGroup;

  @override
  ConsumerState<_HospitalStockMovementSheet> createState() =>
      _HospitalStockMovementSheetState();
}

class _HospitalStockMovementSheetState
    extends ConsumerState<_HospitalStockMovementSheet> {
  static const List<String> _bloodGroups = [
    '0-',
    '0+',
    'A-',
    'A+',
    'B-',
    'B+',
    'AB-',
    'AB+',
  ];

  static const List<String> _targetHospitals = [
    'Kartal Dr. Lütfi Kırdar Şehir Hastanesi',
    'Marmara Ünv. Pendik EAH',
    'Başakşehir Çam ve Sakura Şehir Hastanesi',
    'Göztepe Prof. Dr. Süleyman Yalçın Şehir Hastanesi',
    'Ankara Bilkent Şehir Hastanesi',
    'Ege Üniversitesi Tıp Fakültesi Hastanesi',
  ];

  late String _selectedBloodGroup;
  StockMovementType _movementType = StockMovementType.inbound;
  int _units = 1;

  // Stok Girişi (Kabul) alanları
  StockInboundSource _inboundSource = StockInboundSource.kizilayShipment;
  final TextEditingController _dinCtrl = TextEditingController();
  DateTime? _expiryDate;

  // Stok Çıkışı (Düşüm) alanları
  StockOutboundReason _outboundReason = StockOutboundReason.patientTransfusion;
  final TextEditingController _protocolCtrl = TextEditingController();
  String? _selectedTargetHospital = _targetHospitals.first;
  final TextEditingController _disposalNoteCtrl = TextEditingController();

  String? _errorMessage;
  int _dinSeedCounter = 11200;

  @override
  void initState() {
    super.initState();
    _selectedBloodGroup = widget.initialBloodGroup ?? '0-';
  }

  @override
  void dispose() {
    _dinCtrl.dispose();
    _protocolCtrl.dispose();
    _disposalNoteCtrl.dispose();
    super.dispose();
  }

  void _generateSimulatedDin() {
    final now = DateTime.now();
    _dinSeedCounter += 1;
    final seq = ((now.millisecondsSinceEpoch % 800000) + _dinSeedCounter) %
        999999;
    final unit = Isbt128Service.generate(
      centerCode: '3401',
      collectedAt: now,
      sequence: seq,
      bloodGroup: _selectedBloodGroup,
    );
    setState(() {
      _dinCtrl.text = unit.dinWithCheck;
      if (_movementType == StockMovementType.inbound && _expiryDate == null) {
        _expiryDate = unit.expiresAt;
      }
      _errorMessage = null;
    });
  }

  Future<void> _pickExpiryDate() async {
    final now = DateTime.now();
    final initial = _expiryDate ?? now.add(const Duration(days: 35));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now.add(const Duration(days: 1)) : initial,
      firstDate: now,
      lastDate: now.add(const Duration(days: 365)),
      helpText: 'Son Kullanma Tarihi Seçin',
      cancelText: 'İptal',
      confirmText: 'Seç',
    );
    if (picked != null) {
      setState(() {
        _expiryDate = picked;
        _errorMessage = null;
      });
    }
  }

  String _formatDate(DateTime date) =>
      '${date.day.toString().padLeft(2, '0')}.${date.month.toString().padLeft(2, '0')}.${date.year}';

  void _submit() {
    final din = _dinCtrl.text.trim().toUpperCase();
    if (din.isEmpty) {
      setState(() {
        _errorMessage =
            'ISBT 128 DIN Barkod No zorunludur. Elle girin veya "Otomatik Üret" butonunu kullanın.';
      });
      return;
    }

    final validation = Isbt128Service.validate(din);
    if (!validation.isValid) {
      setState(() {
        _errorMessage = validation.message;
      });
      return;
    }

    if (_movementType == StockMovementType.inbound) {
      if (_expiryDate == null) {
        setState(() {
          _errorMessage = 'Stok girişi (Kabul) için Son Kullanma Tarihi zorunludur.';
        });
        return;
      }
    } else {
      switch (_outboundReason) {
        case StockOutboundReason.patientTransfusion:
          if (_protocolCtrl.text.trim().isEmpty) {
            setState(() {
              _errorMessage =
                  'Hasta Transfüzyonu çıkışı için Hasta Protokol No zorunludur.';
            });
            return;
          }
        case StockOutboundReason.interInstitutionalTransfer:
          if ((_selectedTargetHospital ?? '').trim().isEmpty) {
            setState(() {
              _errorMessage =
                  'Kurumlar Arası Transfer için Hedef Hastane seçimi zorunludur.';
            });
            return;
          }
        case StockOutboundReason.expiredDisposal:
          if (_disposalNoteCtrl.text.trim().isEmpty) {
            setState(() {
              _errorMessage =
                  'Miadı Dolmuş Fire/İmha çıkışı için İmha Tutanak Notu zorunludur.';
            });
            return;
          }
      }
    }

    final user = ref.read(authProvider).user;
    final doctorName = user?.fullName ?? 'Dr. Yetkili Hekim';

    try {
      final entry =
          ref.read(hospitalPortalProvider.notifier).recordStockMovement(
                bloodGroup: _selectedBloodGroup,
                type: _movementType,
                units: _units,
                doctorName: doctorName,
                dinBarcode: validation.normalizedDin ?? din,
                inboundSource: _movementType == StockMovementType.inbound
                    ? _inboundSource
                    : null,
                expiryDate: _movementType == StockMovementType.inbound
                    ? _expiryDate
                    : null,
                outboundReason: _movementType == StockMovementType.outbound
                    ? _outboundReason
                    : null,
                patientProtocolNo:
                    _movementType == StockMovementType.outbound &&
                            _outboundReason ==
                                StockOutboundReason.patientTransfusion
                        ? _protocolCtrl.text.trim()
                        : null,
                targetHospital: _movementType == StockMovementType.outbound &&
                        _outboundReason ==
                            StockOutboundReason.interInstitutionalTransfer
                    ? _selectedTargetHospital
                    : null,
                disposalNote: _movementType == StockMovementType.outbound &&
                        _outboundReason == StockOutboundReason.expiredDisposal
                    ? _disposalNoteCtrl.text.trim()
                    : null,
              );

      ref.read(auditLogProvider.notifier).record(
            action: _movementType == StockMovementType.inbound
                ? AuditAction.stockInboundRecorded
                : AuditAction.stockOutboundRecorded,
            actorName: doctorName,
            actorRole: user?.role.apiValue ?? 'hospital',
            targetId: entry.dinBarcode,
            detail:
                '${entry.bloodGroup} (${entry.isInbound ? "+" : "-"}${entry.units} Ünite) • DIN: ${entry.dinBarcode} • ${entry.justification}',
          );

      Navigator.of(context).pop(entry);
    } on ArgumentError catch (e) {
      setState(() {
        _errorMessage = e.message?.toString() ?? 'Stok hareketi doğrulanamadı.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final stocks = ref.watch(hospitalPortalProvider.select((s) => s.stocks));
    final activeStock =
        stocks.where((s) => s.bloodGroup == _selectedBloodGroup).firstOrNull;
    final availableUnits = activeStock?.availableUnits ?? 0;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        key: const Key('hospital_stock_movement_modal'),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(99),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFDECEE),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.inventory_2_outlined,
                        color: AppTheme.primaryRed,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Kontrollü Kan Bankası Stok Hareketi',
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.darkNavy,
                            ),
                          ),
                          Text(
                            'Tüm giriş ve çıkışlar ISBT 128 DIN barkodu ile denetim izine işlenir.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.slateMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Kapat',
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // İşlem Türü Seçimi (Kabul / Düşüm)
                Row(
                  children: [
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('stock_mode_inbound_chip'),
                        selected: _movementType == StockMovementType.inbound,
                        selectedColor: AppTheme.successGreen,
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(
                            'Stok Girişi (Kabul)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: _movementType == StockMovementType.inbound
                                  ? Colors.white
                                  : AppTheme.darkNavy,
                            ),
                          ),
                        ),
                        onSelected: (_) => setState(() {
                          _movementType = StockMovementType.inbound;
                          _errorMessage = null;
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: ChoiceChip(
                        key: const Key('stock_mode_outbound_chip'),
                        selected: _movementType == StockMovementType.outbound,
                        selectedColor: AppTheme.primaryRed,
                        label: SizedBox(
                          width: double.infinity,
                          child: Text(
                            'Stok Çıkışı (Düşüm)',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 12.5,
                              color: _movementType == StockMovementType.outbound
                                  ? Colors.white
                                  : AppTheme.darkNavy,
                            ),
                          ),
                        ),
                        onSelected: (_) => setState(() {
                          _movementType = StockMovementType.outbound;
                          _errorMessage = null;
                        }),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Kan Grubu ve Ünite Sayısı
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: DropdownButtonFormField<String>(
                        key: const Key('stock_modal_blood_group_dropdown'),
                        value: _selectedBloodGroup,
                        decoration: InputDecoration(
                          labelText: 'Kan Grubu',
                          helperText: 'Mevcut Stok: $availableUnits Ünite',
                          prefixIcon: const Icon(Icons.bloodtype_outlined),
                        ),
                        items: [
                          for (final g in _bloodGroups)
                            DropdownMenuItem(value: g, child: Text(g)),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _selectedBloodGroup = v;
                              _errorMessage = null;
                            });
                          }
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<int>(
                        key: const Key('stock_modal_units_dropdown'),
                        value: _units,
                        decoration: const InputDecoration(
                          labelText: 'Ünite',
                          helperText: 'Miktar',
                        ),
                        items: [
                          for (var i = 1; i <= 10; i++)
                            DropdownMenuItem(value: i, child: Text('$i Ünite')),
                        ],
                        onChanged: (v) {
                          if (v != null) {
                            setState(() {
                              _units = v;
                              _errorMessage = null;
                            });
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // ISBT 128 DIN Barkod No + Otomatik Üret/Simüle Et
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('stock_modal_din_field'),
                        controller: _dinCtrl,
                        textCapitalization: TextCapitalization.characters,
                        decoration: const InputDecoration(
                          labelText: 'ISBT 128 DIN Barkod No *',
                          hintText: 'Örn: G340126011201X',
                          prefixIcon: Icon(Icons.qr_code_scanner_outlined),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 54,
                      child: OutlinedButton.icon(
                        key: const Key('stock_modal_generate_din_btn'),
                        onPressed: _generateSimulatedDin,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.darkNavy,
                          side: const BorderSide(color: AppTheme.darkNavy),
                        ),
                        icon: const Icon(Icons.auto_fix_high, size: 17),
                        label: const Text('Üret'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                if (_movementType == StockMovementType.inbound) ...[
                  // Kaynak Seçimi (Zorunlu)
                  DropdownButtonFormField<StockInboundSource>(
                    key: const Key('stock_modal_inbound_source_dropdown'),
                    value: _inboundSource,
                    decoration: const InputDecoration(
                      labelText: 'Kaynak Seçimi (Zorunlu) *',
                      prefixIcon: Icon(Icons.local_shipping_outlined),
                    ),
                    items: [
                      for (final src in StockInboundSource.values)
                        DropdownMenuItem(
                          value: src,
                          child: Text(src.label),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _inboundSource = v;
                          _errorMessage = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  // Son Kullanma Tarihi (Zorunlu)
                  InkWell(
                    key: const Key('stock_modal_expiry_picker_btn'),
                    onTap: _pickExpiryDate,
                    borderRadius: BorderRadius.circular(14),
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Son Kullanma Tarihi (Zorunlu) *',
                        prefixIcon: Icon(Icons.event_available_outlined),
                        suffixIcon: Icon(Icons.calendar_month_outlined),
                      ),
                      child: Text(
                        _expiryDate == null
                            ? 'Tarih seçmek için dokunun'
                            : _formatDate(_expiryDate!),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: _expiryDate == null
                              ? FontWeight.w500
                              : FontWeight.w700,
                          color: _expiryDate == null
                              ? AppTheme.slateMuted
                              : AppTheme.darkNavy,
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Çıkış Sebebi (Zorunlu)
                  DropdownButtonFormField<StockOutboundReason>(
                    key: const Key('stock_modal_outbound_reason_dropdown'),
                    value: _outboundReason,
                    decoration: const InputDecoration(
                      labelText: 'Çıkış Sebebi (Zorunlu) *',
                      prefixIcon: Icon(Icons.assignment_return_outlined),
                    ),
                    items: [
                      for (final r in StockOutboundReason.values)
                        DropdownMenuItem(
                          value: r,
                          child: Text(r.label),
                        ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        setState(() {
                          _outboundReason = v;
                          _errorMessage = null;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 14),

                  if (_outboundReason ==
                      StockOutboundReason.patientTransfusion) ...[
                    TextFormField(
                      key: const Key('stock_modal_protocol_field'),
                      controller: _protocolCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        labelText: 'Hasta Protokol No (Zorunlu) *',
                        hintText: 'Örn: PRT-2026-8412',
                        prefixIcon: Icon(Icons.badge_outlined),
                      ),
                    ),
                  ] else if (_outboundReason ==
                      StockOutboundReason.interInstitutionalTransfer) ...[
                    DropdownButtonFormField<String>(
                      key: const Key('stock_modal_target_hospital_dropdown'),
                      value: _selectedTargetHospital,
                      isExpanded: true,
                      decoration: const InputDecoration(
                        labelText: 'Hedef Hastane Seçimi (Zorunlu) *',
                        prefixIcon: Icon(Icons.local_hospital_outlined),
                      ),
                      items: [
                        for (final h in _targetHospitals)
                          DropdownMenuItem(
                            value: h,
                            child: Text(
                              h,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (v) {
                        setState(() {
                          _selectedTargetHospital = v;
                          _errorMessage = null;
                        });
                      },
                    ),
                  ] else if (_outboundReason ==
                      StockOutboundReason.expiredDisposal) ...[
                    TextFormField(
                      key: const Key('stock_modal_disposal_note_field'),
                      controller: _disposalNoteCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'İmha Tutanak Notu (Zorunlu) *',
                        hintText:
                            'Örn: Tutanak #IMH-2026-14 — Miadı dolduğu için tıbbi atık prosedürüyle imha edildi.',
                        prefixIcon: Icon(Icons.delete_sweep_outlined),
                      ),
                    ),
                  ],
                ],

                if (_errorMessage != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('stock_modal_error_banner'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: AppTheme.primaryRed.withOpacity(0.4),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          size: 18,
                          color: AppTheme.primaryRed,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.primaryRedDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                const SizedBox(height: 18),
                ElevatedButton.icon(
                  key: const Key('stock_modal_confirm_btn'),
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(48),
                    backgroundColor: _movementType == StockMovementType.inbound
                        ? AppTheme.successGreen
                        : AppTheme.primaryRed,
                    foregroundColor: Colors.white,
                  ),
                  icon: Icon(
                    _movementType == StockMovementType.inbound
                        ? Icons.check_circle_outline
                        : Icons.outbox_outlined,
                  ),
                  label: Text(
                    _movementType == StockMovementType.inbound
                        ? 'Stok Girişini Onayla ve Kaydet'
                        : 'Stok Çıkışını Onayla ve Kaydet',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
