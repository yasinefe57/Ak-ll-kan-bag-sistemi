import 'package:flutter/foundation.dart';

/// Planlı ameliyat için hastane tarafından üretilen aileye özel Takas Kodu kaydı.
@immutable
class SurgeryExchangeOrder {
  const SurgeryExchangeOrder({
    required this.id,
    required this.exchangeCode,
    required this.maskedPatientName,
    required this.maskedProtocolNo,
    required this.hospitalName,
    required this.hospitalCity,
    required this.department,
    required this.bloodGroup,
    required this.unitsRequired,
    required this.unitsFulfilled,
    required this.surgeryDate,
    required this.createdAt,
  });

  final String id;
  final String exchangeCode;
  final String maskedPatientName;
  final String maskedProtocolNo;
  final String hospitalName;
  final String hospitalCity;
  final String department;
  final String bloodGroup;
  final int unitsRequired;
  final int unitsFulfilled;
  final DateTime surgeryDate;
  final DateTime createdAt;

  int get remainingUnits {
    final rem = unitsRequired - unitsFulfilled;
    return rem > 0 ? rem : 0;
  }

  bool get isCompleted => remainingUnits == 0;

  SurgeryExchangeOrder copyWith({int? unitsFulfilled}) {
    return SurgeryExchangeOrder(
      id: id,
      exchangeCode: exchangeCode,
      maskedPatientName: maskedPatientName,
      maskedProtocolNo: maskedProtocolNo,
      hospitalName: hospitalName,
      hospitalCity: hospitalCity,
      department: department,
      bloodGroup: bloodGroup,
      unitsRequired: unitsRequired,
      unitsFulfilled: unitsFulfilled ?? this.unitsFulfilled,
      surgeryDate: surgeryDate,
      createdAt: createdAt,
    );
  }
}

/// Farklı bir şehirde yapılan takas bağışının Ulusal Stok Dengeleme kaydı.
@immutable
class NationalStockBalanceEntry {
  const NationalStockBalanceEntry({
    required this.id,
    required this.exchangeCode,
    required this.sourceCity,
    required this.sourceCenterName,
    required this.targetHospitalName,
    required this.targetCity,
    required this.bloodGroup,
    required this.unitsCredited,
    required this.maskedDonorName,
    required this.recordedAt,
  });

  final String id;
  final String exchangeCode;
  final String sourceCity;
  final String sourceCenterName;
  final String targetHospitalName;
  final String targetCity;
  final String bloodGroup;
  final int unitsCredited;
  final String maskedDonorName;
  final DateTime recordedAt;
}

@immutable
class SurgeryExchangeState {
  const SurgeryExchangeState({
    required this.orders,
    required this.balanceLedger,
  });

  final List<SurgeryExchangeOrder> orders;
  final List<NationalStockBalanceEntry> balanceLedger;

  SurgeryExchangeState copyWith({
    List<SurgeryExchangeOrder>? orders,
    List<NationalStockBalanceEntry>? balanceLedger,
  }) {
    return SurgeryExchangeState(
      orders: orders ?? this.orders,
      balanceLedger: balanceLedger ?? this.balanceLedger,
    );
  }
}
