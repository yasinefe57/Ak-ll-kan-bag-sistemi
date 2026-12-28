import 'dart:math' as math;

import 'package:dio/dio.dart';

import '../../../core/cache/local_cache.dart';
import '../models/blood_request_model.dart';

/// Acil kan taleplerini oluşturan, iki aşamalı hastane onayı, anti-spam
/// (1 aktif talep, 24s cooldown, 24s TTL otomatik arşivleme, 3 raporda gizleme)
/// ve sayfalı + önbellekli listeleme kurallarını uygulayan depo.
class BloodRequestRepository {
  BloodRequestRepository({
    required Dio dio,
    LocalCache<PaginatedResult<BloodRequestItem>>? cache,
  })  : _dio = dio,
        _cache = cache ??
            LocalCache<PaginatedResult<BloodRequestItem>>(
              defaultTtl: const Duration(minutes: 2),
            );

  final Dio _dio;
  final LocalCache<PaginatedResult<BloodRequestItem>> _cache;

  final List<BloodRequestItem> _localStore = [
    // --- Hastane Onayı Bekleyen (Pending) Vatandaş Talepleri ---
    BloodRequestItem(
      id: 'req-pend-201',
      hospitalName: 'İstanbul Şehir Hastanesi',
      approximateArea: 'Başakşehir Yerleşkesi',
      department: 'Acil Servis (Kırmızı Alan)',
      protocolNo: 'PRT-2026-9104',
      requesterId: 'vatandas.9104@enabiz.sim.tr',
      requesterNameMasked: 'K*** Ö***',
      bloodGroup: '0-',
      unitsNeeded: 2,
      urgency: RequestUrgency.critical,
      latitude: 41.1066,
      longitude: 28.7810,
      createdAt: DateTime.now().subtract(const Duration(minutes: 8)),
      status: 'pending',
      verificationStatus: RequestVerificationStatus.pendingHospitalApproval,
      smsOtpVerified: true,
      notes: 'Hasta yakını başvurusu — protokol barkodu ile doğrulama bekliyor.',
    ),
    BloodRequestItem(
      id: 'req-pend-202',
      hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
      approximateArea: 'Fatih / Çapa Bölgesi',
      department: 'Kalp ve Damar Cerrahisi',
      protocolNo: 'PRT-2026-9118',
      requesterId: 'vatandas.9118@enabiz.sim.tr',
      requesterNameMasked: 'D*** S***',
      bloodGroup: 'A-',
      unitsNeeded: 1,
      urgency: RequestUrgency.urgent,
      latitude: 41.0186,
      longitude: 28.9344,
      createdAt: DateTime.now().subtract(const Duration(minutes: 23)),
      status: 'pending',
      verificationStatus: RequestVerificationStatus.pendingHospitalApproval,
      smsOtpVerified: true,
      notes: 'Planlı operasyon öncesi destek talebi.',
    ),
    // --- Doğrulanmış Kurumsal Talepler (Yayında) ---
    BloodRequestItem(
      id: 'req-101',
      hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
      approximateArea: 'Fatih / Çapa Bölgesi',
      department: 'Acil Servis (Kırmızı Alan)',
      protocolNo: 'PRT-2026-8412',
      bloodGroup: '0-',
      unitsNeeded: 2,
      unitsFulfilled: 1,
      urgency: RequestUrgency.critical,
      latitude: 41.0186,
      longitude: 28.9344,
      createdAt: DateTime.now().subtract(const Duration(hours: 7, minutes: 20)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
      notes: 'Acil cerrahi müdahale için taze kan ihtiyacı.',
    ),
    BloodRequestItem(
      id: 'req-106',
      hospitalName: 'İstanbul Şehir Hastanesi',
      approximateArea: 'Başakşehir Yerleşkesi',
      department: 'Acil Tıp • Transfüzyon Merkezi',
      protocolNo: 'PRT-2026-8450',
      bloodGroup: 'A-',
      unitsNeeded: 2,
      urgency: RequestUrgency.critical,
      latitude: 41.1066,
      longitude: 28.7810,
      createdAt: DateTime.now().subtract(const Duration(minutes: 22)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
      notes: 'Travma acil servisi için doğrulanmış kurumsal kan talebi.',
    ),
    BloodRequestItem(
      id: 'req-102',
      hospitalName: 'Göztepe Prof. Dr. Süleyman Yalçın Şehir Hastanesi',
      approximateArea: 'Kadıköy / Göztepe',
      department: 'Yoğun Bakım Ünitesi',
      protocolNo: 'PRT-2026-8395',
      bloodGroup: 'A+',
      unitsNeeded: 1,
      urgency: RequestUrgency.urgent,
      latitude: 40.9857,
      longitude: 29.0575,
      createdAt: DateTime.now().subtract(const Duration(minutes: 42)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
    ),
    BloodRequestItem(
      id: 'req-103',
      hospitalName: 'Başakşehir Çam ve Sakura Şehir Hastanesi',
      approximateArea: 'Başakşehir Yerleşkesi',
      department: 'Kalp ve Damar Cerrahisi',
      protocolNo: 'PRT-2026-8340',
      bloodGroup: 'B-',
      unitsNeeded: 3,
      unitsFulfilled: 1,
      urgency: RequestUrgency.critical,
      latitude: 41.1066,
      longitude: 28.7810,
      createdAt: DateTime.now().subtract(const Duration(hours: 5, minutes: 20)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
    ),
    BloodRequestItem(
      id: 'req-104',
      hospitalName: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
      approximateArea: 'Kadıköy Rıhtım Bölgesi',
      department: 'Hematoloji Servisi',
      protocolNo: 'PRT-2026-8290',
      bloodGroup: 'AB+',
      unitsNeeded: 1,
      urgency: RequestUrgency.normal,
      latitude: 40.9909,
      longitude: 29.0233,
      createdAt: DateTime.now().subtract(const Duration(hours: 2, minutes: 10)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
    ),
    BloodRequestItem(
      id: 'req-105',
      hospitalName: 'Şişli Hamidiye Etfal Eğitim ve Araştırma Hastanesi',
      approximateArea: 'Şişli / Seyrantepe',
      department: 'Ortopedi ve Travmatoloji',
      protocolNo: 'PRT-2026-8215',
      bloodGroup: '0+',
      unitsNeeded: 2,
      urgency: RequestUrgency.urgent,
      latitude: 41.1032,
      longitude: 28.9875,
      createdAt: DateTime.now().subtract(const Duration(hours: 3)),
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      smsOtpVerified: true,
    ),
  ];

  /// 24 saat içinde hastane tarafından yenilenmeyen aktif talepleri otomatik arşivler (TTL).
  /// Arşivlenen taleplerin listesini döndürür.
  List<BloodRequestItem> archiveExpiredRequests({DateTime? now}) {
    final checkTime = now ?? DateTime.now();
    final archived = <BloodRequestItem>[];
    for (var i = 0; i < _localStore.length; i++) {
      final item = _localStore[i];
      if (item.isActiveForUserLimit && item.isExpiredAt(checkTime)) {
        final updated = item.copyWith(
          status: 'archived',
          verificationStatus: RequestVerificationStatus.archivedExpired,
        );
        _localStore[i] = updated;
        archived.add(updated);
      }
    }
    if (archived.isNotEmpty) {
      _cache.clear();
    }
    return archived;
  }

  /// Hastane onayı bekleyen tüm vatandaş taleplerini döndürür.
  List<BloodRequestItem> getPendingRequests({DateTime? now}) {
    archiveExpiredRequests(now: now);
    return _localStore.where((r) => r.isPendingApproval).toList(growable: false);
  }

  /// Yayındaki tüm doğrulanmış kurumsal talepleri döndürür.
  List<BloodRequestItem> getVerifiedPublicRequests({DateTime? now}) {
    archiveExpiredRequests(now: now);
    return _localStore.where((r) => r.isPubliclyVisible).toList(growable: false);
  }

  /// Tüm yerel kayıtları (arşiv/gizli/reddedilen dahil) salt okunur döndürür.
  List<BloodRequestItem> getAllRequestsSnapshot() =>
      List<BloodRequestItem>.unmodifiable(_localStore);

  /// Sayfalı yayındaki (Doğrulanmış Kurumsal + < 3 rapor) aktif kan taleplerini döndürür.
  Future<PaginatedResult<BloodRequestItem>> fetchRequests({
    int page = 1,
    int pageSize = 4,
    String? bloodGroupFilter,
    bool forceRefresh = false,
    DateTime? now,
  }) async {
    archiveExpiredRequests(now: now);

    final cacheKey = 'req_${bloodGroupFilter ?? 'all'}_p${page}_s$pageSize';
    if (!forceRefresh) {
      final cached = _cache.get(cacheKey);
      if (cached != null) return cached;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/requests',
        queryParameters: {
          'page': page,
          'page_size': pageSize,
          'status': 'open',
          'verification_status':
              RequestVerificationStatus.verifiedInstitutional.apiValue,
          if (bloodGroupFilter != null) 'blood_group': bloodGroupFilter,
        },
      );

      final data = response.data;
      if (data != null && data['items'] is List) {
        final items = (data['items'] as List)
            .whereType<Map<String, dynamic>>()
            .map(BloodRequestItem.fromJson)
            .where((r) => r.isPubliclyVisible)
            .toList();
        final totalCount = (data['total'] as num?)?.toInt() ?? items.length;
        final result = PaginatedResult<BloodRequestItem>(
          items: items,
          page: page,
          pageSize: pageSize,
          totalCount: totalCount,
        );
        _cache.set(cacheKey, result);
        return result;
      }
    } catch (_) {
      // Backend çevrimdışıysa yerel bellek deposundan sayfalı sonuç üretilir.
    }

    final filtered = _localStore
        .where((r) =>
            r.isPubliclyVisible &&
            (bloodGroupFilter == null || r.bloodGroup == bloodGroupFilter))
        .toList();

    final start = (page - 1) * pageSize;
    final items = start >= filtered.length
        ? <BloodRequestItem>[]
        : filtered.sublist(start, math.min(start + pageSize, filtered.length));

    final fallback = PaginatedResult<BloodRequestItem>(
      items: items,
      page: page,
      pageSize: pageSize,
      totalCount: filtered.length,
    );
    _cache.set(cacheKey, fallback);
    return fallback;
  }

  /// Anti-spam kurallarını doğrular:
  /// - Kullanıcı başına en fazla 1 aktif acil talep
  /// - Aynı kullanıcı için 24 saat cooldown
  /// - Aynı hasta protokol/barkod numarası için 24 saat cooldown
  void validateAntiSpamRules({
    required String? requesterId,
    required String protocolNo,
    DateTime? now,
  }) {
    final checkTime = now ?? DateTime.now();
    archiveExpiredRequests(now: checkTime);

    final normalizedProtocol = protocolNo.trim().toUpperCase();
    final normalizedRequester = requesterId?.trim().toLowerCase();

    if (normalizedRequester != null && normalizedRequester.isNotEmpty) {
      final hasActiveRequest = _localStore.any(
        (r) =>
            r.requesterId?.toLowerCase() == normalizedRequester &&
            r.isActiveForUserLimit,
      );
      if (hasActiveRequest) {
        throw const RequestPolicyException(
          'Kullanıcı başına en fazla 1 aktif acil kan talebi açılabilir. Mevcut talebinizin sonuçlanmasını bekleyin.',
          code: 'active_limit_exceeded',
        );
      }

      final recentByUser = _localStore.any(
        (r) =>
            r.requesterId?.toLowerCase() == normalizedRequester &&
            checkTime.difference(r.createdAt) <
                BloodRequestItem.cooldownDuration,
      );
      if (recentByUser) {
        throw const RequestPolicyException(
          'Aynı kullanıcı 24 saat içinde yeni bir acil kan talebi açamaz (bekleme süresi / cooldown).',
          code: 'user_cooldown',
        );
      }
    }

    if (normalizedProtocol.isNotEmpty) {
      final recentByProtocol = _localStore.any(
        (r) =>
            r.protocolNo.trim().toUpperCase() == normalizedProtocol &&
            checkTime.difference(r.createdAt) <
                BloodRequestItem.cooldownDuration,
      );
      if (recentByProtocol) {
        throw const RequestPolicyException(
          'Bu hasta protokol/barkod numarası için son 24 saat içinde zaten bir talep oluşturulmuş (cooldown).',
          code: 'protocol_cooldown',
        );
      }
    }
  }

  /// Yeni acil kan talebi oluşturur.
  /// Vatandaş/hasta yakını talepleri doğrudan yayına girmez;
  /// `RequestVerificationStatus.pendingHospitalApproval` durumuna düşer.
  Future<BloodRequestItem> createRequest({
    required String hospitalName,
    required String approximateArea,
    required String bloodGroup,
    required int unitsNeeded,
    required RequestUrgency urgency,
    required double latitude,
    required double longitude,
    String? notes,
    String department = 'Acil Servis (Kırmızı Alan)',
    String protocolNo = '',
    String? requesterId,
    String? requesterNameMasked,
    bool isInstitutionalCreator = false,
    bool smsOtpVerified = false,
    bool enforceAntiSpam = false,
    DateTime? now,
  }) async {
    final createdTime = now ?? DateTime.now();

    if (enforceAntiSpam && !isInstitutionalCreator) {
      validateAntiSpamRules(
        requesterId: requesterId,
        protocolNo: protocolNo,
        now: createdTime,
      );
    }

    final initialVerificationStatus = isInstitutionalCreator
        ? RequestVerificationStatus.verifiedInstitutional
        : RequestVerificationStatus.pendingHospitalApproval;

    final draft = BloodRequestItem(
      id: 'req-${createdTime.millisecondsSinceEpoch}',
      hospitalName: hospitalName.trim(),
      approximateArea: approximateArea.trim(),
      department: department.trim().isEmpty
          ? 'Acil Servis (Kırmızı Alan)'
          : department.trim(),
      protocolNo: protocolNo.trim().toUpperCase(),
      requesterId: requesterId,
      requesterNameMasked: requesterNameMasked,
      bloodGroup: bloodGroup,
      unitsNeeded: unitsNeeded,
      urgency: urgency,
      latitude: latitude,
      longitude: longitude,
      createdAt: createdTime,
      lastRenewedAt: createdTime,
      status: isInstitutionalCreator ? 'open' : 'pending',
      verificationStatus: initialVerificationStatus,
      smsOtpVerified: smsOtpVerified,
      notes: notes?.trim(),
    );

    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/api/v1/requests',
        data: draft.toCreatePayload(),
      );
      final data = response.data;
      if (data != null && data['id'] != null) {
        final created = BloodRequestItem.fromJson({
          ...data,
          'approximate_area': approximateArea,
          'department': draft.department,
          'protocol_no': draft.protocolNo,
          'verification_status': initialVerificationStatus.apiValue,
          'sms_otp_verified': smsOtpVerified,
        });
        _localStore.insert(0, created);
        _cache.clear();
        return created;
      }
    } catch (_) {
      // Çevrimdışı/demo ortamında yerel listeye kaydedilerek akış tamamlanır.
    }

    _localStore.insert(0, draft);
    _cache.clear();
    return draft;
  }

  /// Hastane/Hekim onayı: Bekleyen vatandaş talebini "Doğrulanmış Kurumsal Talep"
  /// rozetiyle yayına alır.
  BloodRequestItem? approvePendingRequest(String requestId, {DateTime? now}) {
    final index = _localStore.indexWhere((r) => r.id == requestId);
    if (index == -1) return null;
    final approveTime = now ?? DateTime.now();
    final updated = _localStore[index].copyWith(
      status: 'open',
      verificationStatus: RequestVerificationStatus.verifiedInstitutional,
      lastRenewedAt: approveTime,
    );
    _localStore[index] = updated;
    _cache.clear();
    return updated;
  }

  /// Hastane/Hekim reddi: Bekleyen vatandaş talebini gerekçesiyle reddeder.
  BloodRequestItem? rejectPendingRequest(
    String requestId, {
    String reason = 'Protokol/barkod doğrulanamadı.',
  }) {
    final index = _localStore.indexWhere((r) => r.id == requestId);
    if (index == -1) return null;
    final updated = _localStore[index].copyWith(
      status: 'rejected',
      verificationStatus: RequestVerificationStatus.rejected,
      rejectionReason: reason,
    );
    _localStore[index] = updated;
    _cache.clear();
    return updated;
  }

  /// Hastane tarafından 24 saatlik TTL süresini yeniler.
  BloodRequestItem? renewRequestTtl(String requestId, {DateTime? now}) {
    final index = _localStore.indexWhere((r) => r.id == requestId);
    if (index == -1) return null;
    final updated = _localStore[index].copyWith(
      lastRenewedAt: now ?? DateTime.now(),
    );
    _localStore[index] = updated;
    _cache.clear();
    return updated;
  }

  /// Hekim tarafından ihtiyaç karşılandığında talebi 24 saati beklemeden kapatır.
  BloodRequestItem? closeRequestAsFulfilled(String requestId) {
    final index = _localStore.indexWhere((r) => r.id == requestId);
    if (index == -1) return null;
    final current = _localStore[index];
    final updated = current.copyWith(
      status: 'closed',
      unitsFulfilled: current.unitsNeeded,
      verificationStatus: RequestVerificationStatus.fulfilledClosed,
    );
    _localStore[index] = updated;
    _cache.clear();
    return updated;
  }

  /// Donör veya Hastane tarafından "Şüpheli Talep Bildir" aksiyonu.
  /// 3 rapora ulaşan talep otomatik gizlenir (`hiddenSuspicious`).
  BloodRequestItem reportSuspiciousRequest({
    required String requestId,
    required String reporterId,
  }) {
    final index = _localStore.indexWhere((r) => r.id == requestId);
    if (index == -1) {
      throw const RequestPolicyException(
        'Bildirilecek kan talebi bulunamadı.',
        code: 'not_found',
      );
    }

    final current = _localStore[index];
    final normalizedReporter = reporterId.trim().toLowerCase();
    if (current.reportedBy.contains(normalizedReporter)) {
      throw const RequestPolicyException(
        'Bu talebi daha önce şüpheli olarak bildirdiniz.',
        code: 'duplicate_report',
      );
    }

    final newReporters = [...current.reportedBy, normalizedReporter];
    final newCount = current.reportCount + 1;
    final shouldHide =
        newCount >= BloodRequestItem.maxSuspiciousReportsBeforeHide;

    final updated = current.copyWith(
      reportCount: newCount,
      reportedBy: newReporters,
      status: shouldHide ? 'hidden' : current.status,
      verificationStatus: shouldHide
          ? RequestVerificationStatus.hiddenSuspicious
          : current.verificationStatus,
    );

    _localStore[index] = updated;
    _cache.clear();
    return updated;
  }
}
