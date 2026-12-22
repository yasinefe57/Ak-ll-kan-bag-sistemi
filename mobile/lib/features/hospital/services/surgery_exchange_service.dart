import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/security/audit_log.dart';
import '../../../core/security/privacy_masker.dart';
import '../models/surgery_exchange_models.dart';

class SurgeryExchangeException implements Exception {
  const SurgeryExchangeException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Şehirler Arası Planlı Ameliyat & Takas Bağışı + Ulusal Stok Dengeleme Motoru.
class SurgeryExchangeNotifier extends StateNotifier<SurgeryExchangeState> {
  SurgeryExchangeNotifier(this._ref)
      : super(
          SurgeryExchangeState(
            orders: [
              SurgeryExchangeOrder(
                id: 'sx-1',
                exchangeCode: 'TKS-ANK-2026-4812',
                maskedPatientName: PrivacyMasker.maskName('Ahmet Kaya'),
                maskedProtocolNo: PrivacyMasker.maskProtocolNo('PRT-2026-7712'),
                hospitalName: 'Ankara Bilkent Şehir Hastanesi',
                hospitalCity: 'Ankara',
                department: 'Kalp ve Damar Cerrahisi',
                bloodGroup: 'A+',
                unitsRequired: 4,
                unitsFulfilled: 2,
                surgeryDate: DateTime.now().add(const Duration(days: 5)),
                createdAt: DateTime.now().subtract(const Duration(days: 1)),
              ),
              SurgeryExchangeOrder(
                id: 'sx-2',
                exchangeCode: 'TKS-IST-2026-3190',
                maskedPatientName: PrivacyMasker.maskName('Zeynep Arslan'),
                maskedProtocolNo: PrivacyMasker.maskProtocolNo('PRT-2026-6620'),
                hospitalName: 'İstanbul Çam ve Sakura Şehir Hastanesi',
                hospitalCity: 'İstanbul',
                department: 'Ortopedi ve Travmatoloji',
                bloodGroup: '0-',
                unitsRequired: 3,
                unitsFulfilled: 1,
                surgeryDate: DateTime.now().add(const Duration(days: 3)),
                createdAt: DateTime.now().subtract(const Duration(hours: 14)),
              ),
            ],
            balanceLedger: [
              NationalStockBalanceEntry(
                id: 'bal-1',
                exchangeCode: 'TKS-ANK-2026-4812',
                sourceCity: 'İzmir',
                sourceCenterName: 'İzmir Konak Kan Bağışı Merkezi',
                targetHospitalName: 'Ankara Bilkent Şehir Hastanesi',
                targetCity: 'Ankara',
                bloodGroup: 'A+',
                unitsCredited: 2,
                maskedDonorName: PrivacyMasker.maskName('Murat Kaya'),
                recordedAt: DateTime.now().subtract(const Duration(hours: 6)),
              ),
            ],
          ),
        );

  final Ref _ref;

  /// Hastane / Hekim panelinden planlı ameliyat için aileye özel Takas Kodu üretir.
  SurgeryExchangeOrder createExchangeOrder({
    required String patientName,
    required String protocolNo,
    required String hospitalName,
    required String hospitalCity,
    required String department,
    required String bloodGroup,
    required int unitsRequired,
    required DateTime surgeryDate,
  }) {
    if (unitsRequired < 1 || unitsRequired > 20) {
      throw const SurgeryExchangeException(
        'Gereken ünite sayısı 1 ile 20 arasında olmalıdır.',
      );
    }
    final cityPrefix = hospitalCity
        .toUpperCase()
        .replaceAll('İ', 'I')
        .replaceAll('Ş', 'S')
        .replaceAll('Ç', 'C')
        .replaceAll('Ü', 'U')
        .replaceAll('Ö', 'O')
        .replaceAll('Ğ', 'G')
        .replaceAll(RegExp(r'[^A-Z]'), '');
    final prefix =
        cityPrefix.length >= 3 ? cityPrefix.substring(0, 3) : cityPrefix.padRight(3, 'X');
    final suffix = (1000 + (state.orders.length * 137 + unitsRequired * 41) % 9000)
        .toString();
    final code = 'TKS-$prefix-2026-$suffix';

    final order = SurgeryExchangeOrder(
      id: 'sx-${DateTime.now().millisecondsSinceEpoch}',
      exchangeCode: code,
      maskedPatientName: PrivacyMasker.maskName(patientName),
      maskedProtocolNo: PrivacyMasker.maskProtocolNo(protocolNo),
      hospitalName: hospitalName,
      hospitalCity: hospitalCity,
      department: department,
      bloodGroup: bloodGroup,
      unitsRequired: unitsRequired,
      unitsFulfilled: 0,
      surgeryDate: surgeryDate,
      createdAt: DateTime.now(),
    );

    state = state.copyWith(orders: [order, ...state.orders]);
    _ref.read(auditLogProvider.notifier).record(
      action: AuditAction.surgeryExchangeCodeCreated,
      actorName: hospitalName,
      actorRole: 'hospital',
      targetId: order.exchangeCode,
      detail:
          'Planlı ameliyat takas kodu üretildi ($bloodGroup, $unitsRequired ünite, ${order.hospitalCity})',
    );
    return order;
  }

  /// Takas kodunu doğrular (bulunamazsa veya kota doluysa null/hata).
  SurgeryExchangeOrder? findByCode(String rawCode) {
    final normalized = rawCode.trim().toUpperCase();
    for (final order in state.orders) {
      if (order.exchangeCode.toUpperCase() == normalized) {
        return order;
      }
    }
    return null;
  }

  /// Başka bir şehirdeki akraba/gönüllünün yaptığı bağışı takas koduyla eşleştirir:
  /// 1) Hastanın ameliyat kotasından 1 ünite düşer,
  /// 2) Ulusal Stok Dengeleme Kaydı'na mahsuplaşma satırı işler.
  NationalStockBalanceEntry redeemExchangeCode({
    required String exchangeCode,
    required String sourceCity,
    required String sourceCenterName,
    required String donorName,
  }) {
    final normalized = exchangeCode.trim().toUpperCase();
    final index = state.orders.indexWhere(
      (o) => o.exchangeCode.toUpperCase() == normalized,
    );
    if (index == -1) {
      throw const SurgeryExchangeException(
        'Girilen Ameliyat Takas Kodu bulunamadı. Lütfen kodu kontrol ediniz.',
      );
    }

    final targetOrder = state.orders[index];
    if (targetOrder.isCompleted) {
      throw const SurgeryExchangeException(
        'Bu ameliyatın kan kotası tamamen karşılanmıştır.',
      );
    }

    final updatedOrder = targetOrder.copyWith(
      unitsFulfilled: targetOrder.unitsFulfilled + 1,
    );
    final updatedOrders = [...state.orders];
    updatedOrders[index] = updatedOrder;

    final balanceEntry = NationalStockBalanceEntry(
      id: 'bal-${DateTime.now().millisecondsSinceEpoch}',
      exchangeCode: targetOrder.exchangeCode,
      sourceCity: sourceCity,
      sourceCenterName: sourceCenterName,
      targetHospitalName: targetOrder.hospitalName,
      targetCity: targetOrder.hospitalCity,
      bloodGroup: targetOrder.bloodGroup,
      unitsCredited: 1,
      maskedDonorName: PrivacyMasker.maskName(donorName),
      recordedAt: DateTime.now(),
    );

    state = state.copyWith(
      orders: updatedOrders,
      balanceLedger: [balanceEntry, ...state.balanceLedger],
    );

    _ref.read(auditLogProvider.notifier).record(
      action: AuditAction.surgeryExchangeRedeemed,
      actorName: donorName,
      actorRole: 'donor',
      targetId: targetOrder.exchangeCode,
      detail:
          '$sourceCity -> ${targetOrder.hospitalCity} (${targetOrder.bloodGroup}) ulusal stok dengeleme +1 ünite; kalan kota: ${updatedOrder.remainingUnits}',
    );
    return balanceEntry;
  }
}

final surgeryExchangeProvider =
    StateNotifierProvider<SurgeryExchangeNotifier, SurgeryExchangeState>(
  (ref) => SurgeryExchangeNotifier(ref),
);
