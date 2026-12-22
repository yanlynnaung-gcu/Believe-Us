import 'package:dio/dio.dart';
import 'package:fpdart/fpdart.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/emergency/domain/emergency_sos_model.dart';

part 'emergency_repository.g.dart';

class EmergencyRepository {
  final Dio _dio;

  EmergencyRepository({required Dio dio}) : _dio = dio;

  Future<Either<Failure, EmergencySOSModel>> sendEmergencyAlert({
    required double latitude,
    required double longitude,
    required String message,
    String? address,
    int? timestamp,
  }) async {
    try {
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

      if (response.statusCode == 200 && response.data is Map<String, dynamic>) {
        final model = EmergencySOSModel.fromJson(
          Map<String, dynamic>.from(response.data as Map),
          isSender: true,
        );
        return right(model);
      }

      return left(
        Failure.server('Unexpected emergency response: ${response.statusCode}'),
      );
    } on DioException catch (dioErr) {
      return left(
        Failure.server(dioErr.message ?? 'Failed to reach emergency SOS service'),
      );
    } catch (e) {
      return left(Failure.server('Failed to dispatch SOS alert: $e'));
    }
  }

  Future<Either<Failure, List<EmergencySOSModel>>> fetchUnacknowledgedAlerts() async {
    try {
      final response = await _dio.get(ApiEndpoints.emergencyUnacknowledgedPath);
      if (response.statusCode == 200 && response.data is List) {
        final alerts = (response.data as List)
            .whereType<Map>()
            .map((raw) => EmergencySOSModel.fromJson(
                  Map<String, dynamic>.from(raw),
                  isSender: false,
                ))
            .toList();
        return right(alerts);
      }
      return left(
        Failure.server('Unexpected unacknowledged SOS response: ${response.statusCode}'),
      );
    } on DioException catch (dioErr) {
      return left(
        Failure.server(dioErr.message ?? 'Failed to fetch unacknowledged SOS alerts'),
      );
    } catch (e) {
      return left(Failure.server('Failed to fetch unacknowledged SOS alerts: $e'));
    }
  }

  Future<Either<Failure, bool>> acknowledgeAlert(String alertId) async {
    try {
      final response = await _dio.post(
        ApiEndpoints.emergencyAcknowledgePath(alertId),
      );
      if (response.statusCode == 200) {
        return right(true);
      }
      return left(
        Failure.server('Unexpected acknowledge SOS response: ${response.statusCode}'),
      );
    } on DioException catch (dioErr) {
      return left(
        Failure.server(dioErr.message ?? 'Failed to acknowledge SOS alert'),
      );
    } catch (e) {
      return left(Failure.server('Failed to acknowledge SOS alert: $e'));
    }
  }
}

@Riverpod(keepAlive: true)
EmergencyRepository emergencyRepository(Ref ref) {
  return EmergencyRepository(
    dio: ref.watch(dioClientProvider),
  );
}
