import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/emergency/domain/emergency_sos_model.dart';

part 'emergency_repository.g.dart';

class EmergencyRepository with ExceptionHandlerMixin {
  final Dio _dio;

  EmergencyRepository({required Dio dio}) : _dio = dio;

  Future<Either<Failure, EmergencySOSModel>> sendEmergencyAlert({
    required double latitude,
    required double longitude,
    required String message,
    String? address,
    int? timestamp,
  }) {
    return handleEither(
      () async {
        final response = await _dio.post(
          ApiEndpoints.emergencyPath,
          data: {
            'latitude': latitude,
            'longitude': longitude,
            'message': message,
            'address': address ?? '',
            'timestamp': timestamp ?? DateTime.now().millisecondsSinceEpoch,
          },
        );

        if (response.statusCode == 200 &&
            response.data is Map<String, dynamic>) {
          return EmergencySOSModel.fromJson(
            Map<String, dynamic>.from(response.data as Map),
            isSender: true,
          );
        }

        throw ServerException(
          'Unexpected emergency response. Please try again.',
          statusCode: response.statusCode,
        );
      },
      context: 'EmergencyRepo.sendEmergencyAlert',
      fallbackMessage: 'Failed to reach emergency SOS service.',
    );
  }

  Future<Either<Failure, List<EmergencySOSModel>>>
  fetchUnacknowledgedAlerts() {
    return handleEither(
      () async {
        final response = await _dio.get(ApiEndpoints.emergencyUnacknowledgedPath);
        if (response.statusCode == 200 && response.data is List) {
          return (response.data as List)
              .whereType<Map>()
              .map(
                (raw) => EmergencySOSModel.fromJson(
                  Map<String, dynamic>.from(raw),
                  isSender: false,
                ),
              )
              .toList();
        }
        throw ServerException(
          'Unexpected unacknowledged SOS response. Please try again.',
          statusCode: response.statusCode,
        );
      },
      context: 'EmergencyRepo.fetchUnacknowledgedAlerts',
      fallbackMessage: 'Failed to fetch unacknowledged SOS alerts.',
    );
  }

  Future<Either<Failure, bool>> acknowledgeAlert(String alertId) {
    return handleEither(
      () async {
        final response = await _dio.post(
          ApiEndpoints.emergencyAcknowledgePath(alertId),
        );
        if (response.statusCode == 200) {
          return true;
        }
        throw ServerException(
          'Unexpected acknowledge SOS response. Please try again.',
          statusCode: response.statusCode,
        );
      },
      context: 'EmergencyRepo.acknowledgeAlert',
      fallbackMessage: 'Failed to acknowledge SOS alert.',
    );
  }
}

@Riverpod(keepAlive: true)
EmergencyRepository emergencyRepository(Ref ref) {
  return EmergencyRepository(
    dio: ref.watch(dioClientProvider),
  );
}
