import 'package:flutter/foundation.dart';

/// Canlı Acil Paylaşım Kartı durumu.
enum LiveShareStatus {
  active('Aktif Çağrı'),
  fulfilled('İhtiyaç Karşılandı — Artık Aramayın');

  const LiveShareStatus(this.label);
  final String label;
}

/// Hastane onaylı acil kan talebi için dinamik paylaşım kartı modeli.
@immutable
class LiveShareCardData {
  const LiveShareCardData({
    required this.requestId,
    required this.shareCode,
    required this.shareUrl,
    required this.bloodGroup,
    required this.hospitalName,
    required this.department,
    required this.approximateArea,
    required this.unitsNeeded,
    required this.unitsFound,
    required this.status,
    required this.relativeContactVisible,
    required this.locationDetailVisible,
    this.maskedContactPhone,
    this.maskedContactName,
    this.closedAt,
  });

  final String requestId;
  final String shareCode;
  final String shareUrl;
  final String bloodGroup;
  final String hospitalName;
  final String department;
  final String approximateArea;
  final int unitsNeeded;
  final int unitsFound;
  final LiveShareStatus status;
  final bool relativeContactVisible;
  final bool locationDetailVisible;
  final String? maskedContactPhone;
  final String? maskedContactName;
  final DateTime? closedAt;

  bool get isFulfilled =>
      status == LiveShareStatus.fulfilled || unitsFound >= unitsNeeded;

  int get remainingUnits {
    final rem = unitsNeeded - unitsFound;
    return rem > 0 ? rem : 0;
  }

  double get progressRatio {
    if (unitsNeeded <= 0) return 1.0;
    final ratio = unitsFound / unitsNeeded;
    return ratio.clamp(0.0, 1.0);
  }

  /// Anlık doluluk durum mesajı:
  /// - "4 üniteden 3'ü bulundu, son 1 ünite kaldı"
  /// - "İhtiyaç Karşılandı — Artık Aramayın"
  String get liveProgressHeadline {
    if (isFulfilled) {
      return 'İhtiyaç Karşılandı — Artık Aramayın';
    }
    if (remainingUnits == 1) {
      return "$unitsNeeded üniteden $unitsFound'ü bulundu, son 1 ünite kaldı";
    }
    return "$unitsNeeded üniteden $unitsFound'i bulundu, $remainingUnits ünite kaldı";
  }

  LiveShareCardData copyWith({
    int? unitsFound,
    LiveShareStatus? status,
    bool? relativeContactVisible,
    bool? locationDetailVisible,
    String? maskedContactPhone,
    bool clearContactPhone = false,
    String? maskedContactName,
    bool clearContactName = false,
    DateTime? closedAt,
  }) {
    return LiveShareCardData(
      requestId: requestId,
      shareCode: shareCode,
      shareUrl: shareUrl,
      bloodGroup: bloodGroup,
      hospitalName: hospitalName,
      department: department,
      approximateArea: approximateArea,
      unitsNeeded: unitsNeeded,
      unitsFound: unitsFound ?? this.unitsFound,
      status: status ?? this.status,
      relativeContactVisible:
          relativeContactVisible ?? this.relativeContactVisible,
      locationDetailVisible:
          locationDetailVisible ?? this.locationDetailVisible,
      maskedContactPhone: clearContactPhone
          ? null
          : (maskedContactPhone ?? this.maskedContactPhone),
      maskedContactName: clearContactName
          ? null
          : (maskedContactName ?? this.maskedContactName),
      closedAt: closedAt ?? this.closedAt,
    );
  }
}
