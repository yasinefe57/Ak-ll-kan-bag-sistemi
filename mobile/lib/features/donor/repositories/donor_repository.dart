import 'package:dio/dio.dart';

import '../../../core/cache/local_cache.dart';
import '../models/donor_models.dart';

/// Bağışçı profili, geçmiş bağışlar ve rozet verilerini yerel önbellekleme (TTL)
/// ile sağlayan depo.
class DonorRepository {
  DonorRepository({
    required Dio dio,
    LocalCache<DonorDashboardBundle>? cache,
  })  : _dio = dio,
        _cache = cache ??
            LocalCache<DonorDashboardBundle>(
              defaultTtl: const Duration(minutes: 5),
            );

  final Dio _dio;
  final LocalCache<DonorDashboardBundle> _cache;

  static const _cacheKey = 'donor_dashboard_bundle';

  Future<DonorDashboardBundle> fetchDashboard({
    bool forceRefresh = false,
    String? fallbackName,
    String? fallbackBloodGroup,
  }) async {
    final cacheKey = '${_cacheKey}_${fallbackName ?? ''}_${fallbackBloodGroup ?? ''}';
    if (!forceRefresh) {
      final cached = _cache.get(cacheKey);
      if (cached != null) return cached;
    }

    try {
      final response = await _dio.get<Map<String, dynamic>>(
        '/api/v1/donors/me/dashboard',
      );
      final data = response.data;
      if (data != null && data['profile'] is Map<String, dynamic>) {
        final profileMap = data['profile'] as Map<String, dynamic>;
        final historyList = (data['history'] as List? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(DonationHistoryItem.fromJson)
            .toList();

        final gender = (profileMap['gender'] as String?) == 'female'
            ? DonorGender.female
            : DonorGender.male;
        final profile = DonorProfileSummary(
          donorName: (profileMap['full_name'] ?? fallbackName ?? 'Bağışçı') as String,
          bloodGroup: (profileMap['blood_group'] ?? fallbackBloodGroup ?? '0+') as String,
          gender: gender,
          totalDonations: (profileMap['total_donations'] as num?)?.toInt() ??
              historyList.length,
          emergencyDonations:
              (profileMap['emergency_donations'] as num?)?.toInt() ??
                  historyList.where((h) => h.isEmergencyResponse).length,
          lastDonationDate: DateTime.tryParse(
            (profileMap['last_donation_date'] ?? '') as String,
          ),
        );

        final bundle = DonorDashboardBundle(
          profile: profile,
          history: historyList,
          badges: profile.evaluateBadges(),
        );
        _cache.set(cacheKey, bundle);
        return bundle;
      }
    } catch (_) {
      // Backend çevrimdışıysa yerel örnek bağışçı verisi döndürülür.
    }

    final fallback = _buildFallbackBundle(
      donorName: fallbackName,
      bloodGroup: fallbackBloodGroup,
    );
    _cache.set(cacheKey, fallback);
    return fallback;
  }

  void invalidateCache() {
    _cache.clear();
  }

  DonorDashboardBundle _buildFallbackBundle({
    String? donorName,
    String? bloodGroup,
  }) {
    final resolvedBlood = bloodGroup ?? '0-';
    final now = DateTime.now();
    final history = [
      DonationHistoryItem(
        id: 'don-1',
        hospitalName: 'İstanbul Tıp Fakültesi Hastanesi',
        approximateArea: 'Fatih / Çapa Bölgesi',
        bloodGroup: resolvedBlood,
        donatedAt: now.subtract(const Duration(days: 62)),
        units: 1,
        isEmergencyResponse: true,
      ),
      DonationHistoryItem(
        id: 'don-2',
        hospitalName: 'Türk Kızılay Kadıköy Kan Bağışı Merkezi',
        approximateArea: 'Kadıköy Rıhtım',
        bloodGroup: resolvedBlood,
        donatedAt: now.subtract(const Duration(days: 175)),
        units: 1,
        isEmergencyResponse: false,
      ),
      DonationHistoryItem(
        id: 'don-3',
        hospitalName: 'Göztepe Şehir Hastanesi Kan Bankası',
        approximateArea: 'Kadıköy / Göztepe',
        bloodGroup: resolvedBlood,
        donatedAt: now.subtract(const Duration(days: 280)),
        units: 1,
        isEmergencyResponse: false,
      ),
    ];

    final profile = DonorProfileSummary(
      donorName: donorName ?? 'Bağışçı',
      bloodGroup: resolvedBlood,
      gender: DonorGender.male,
      totalDonations: history.length,
      emergencyDonations: history.where((h) => h.isEmergencyResponse).length,
      lastDonationDate: history.first.donatedAt,
    );

    return DonorDashboardBundle(
      profile: profile,
      history: history,
      badges: profile.evaluateBadges(),
    );
  }
}

class DonorDashboardBundle {
  const DonorDashboardBundle({
    required this.profile,
    required this.history,
    required this.badges,
  });

  final DonorProfileSummary profile;
  final List<DonationHistoryItem> history;
  final List<DonorBadge> badges;
}
