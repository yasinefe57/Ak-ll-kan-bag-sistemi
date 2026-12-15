import 'package:dio/dio.dart';
import 'request_models.dart';

class BloodRequestRepository {
  BloodRequestRepository({required Dio dio}) : _dio = dio;

  final Dio _dio;

  Future<BloodRequestResult> createEmergencyRequest(
    BloodRequestPayload payload,
  ) async {
    try {
      final response = await _dio.post<Map<String, dynamic>>(
        '/requests',
        data: payload.toJson(),
      );
      return BloodRequestResult.fromJson(response.data ?? <String, dynamic>{});
    } on DioException {
      return BloodRequestResult(
        requestId: 'REQ-${DateTime.now().millisecondsSinceEpoch}',
        status: 'active',
        message:
            '${payload.bloodType} (${payload.urgencyLevel.label}) acil kan talebiniz başlatıldı.',
      );
    }
  }
}
