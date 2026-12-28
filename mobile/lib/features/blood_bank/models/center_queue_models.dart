import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

enum CenterCrowdLevel {
  low('Düşük', AppTheme.successGreen, Color(0xFFECFDF3)),
  medium('Orta', AppTheme.warningAmber, Color(0xFFFFFBEB)),
  high('Yoğun', AppTheme.primaryRed, Color(0xFFFDECEE));

  const CenterCrowdLevel(this.label, this.color, this.bgColor);

  final String label;
  final Color color;
  final Color bgColor;
}

class BloodCenterQueueStatus {
  const BloodCenterQueueStatus({
    required this.centerId,
    required this.centerName,
    required this.district,
    required this.distanceKm,
    required this.isOpen,
    required this.crowdLevel,
    required this.peopleAhead,
    required this.estimatedWaitMinutes,
    this.address = '',
    this.phone = '',
  });

  final String centerId;
  final String centerName;
  final String district;
  final double distanceKm;
  final bool isOpen;
  final CenterCrowdLevel crowdLevel;
  final int peopleAhead;
  final int estimatedWaitMinutes;
  final String address;
  final String phone;

  BloodCenterQueueStatus copyWith({
    CenterCrowdLevel? crowdLevel,
    int? peopleAhead,
    int? estimatedWaitMinutes,
  }) {
    return BloodCenterQueueStatus(
      centerId: centerId,
      centerName: centerName,
      district: district,
      distanceKm: distanceKm,
      isOpen: isOpen,
      crowdLevel: crowdLevel ?? this.crowdLevel,
      peopleAhead: peopleAhead ?? this.peopleAhead,
      estimatedWaitMinutes: estimatedWaitMinutes ?? this.estimatedWaitMinutes,
      address: address,
      phone: phone,
    );
  }
}

class OnlineQueueTicket {
  const OnlineQueueTicket({
    required this.ticketId,
    required this.queueNumber,
    required this.centerId,
    required this.centerName,
    required this.issuedAt,
    required this.peopleAhead,
    required this.estimatedMinutes,
    this.nearTurnNotified = false,
  });

  final String ticketId;
  final String queueNumber;
  final String centerId;
  final String centerName;
  final DateTime issuedAt;
  final int peopleAhead;
  final int estimatedMinutes;
  final bool nearTurnNotified;

  bool get isTurnNear => peopleAhead <= 2;

  OnlineQueueTicket copyWith({
    int? peopleAhead,
    int? estimatedMinutes,
    bool? nearTurnNotified,
  }) {
    return OnlineQueueTicket(
      ticketId: ticketId,
      queueNumber: queueNumber,
      centerId: centerId,
      centerName: centerName,
      issuedAt: issuedAt,
      peopleAhead: peopleAhead ?? this.peopleAhead,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      nearTurnNotified: nearTurnNotified ?? this.nearTurnNotified,
    );
  }
}
