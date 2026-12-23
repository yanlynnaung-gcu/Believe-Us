import 'package:dio/dio.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/pairing/domain/models/couple_space.dart';
import 'package:thae_nge_lay/features/pairing/domain/models/couple_summary.dart';

abstract interface class PairingRemoteDataSource {
  Future<String> getOrCreateInviteCode(String userId);
  Future<String> generateNewInviteCode(String userId);
  Future<CoupleSpace> pairWithCode({
    required String currentUserId,
    required String inviteCode,
  });
  Future<CoupleSpace?> getCoupleSpace(String coupleSpaceId);
  Future<Map<String, dynamic>> checkPairingStatus(String userId);
  Future<CoupleSummary> getCoupleSummary({
    required String coupleSpaceId,
    String? userId,
  });
  Future<CoupleSummary> updateAnniversaryDate({
    required String coupleSpaceId,
    required DateTime anniversaryDate,
  });
  Future<void> unpair(String coupleSpaceId);
}

class PairingRemoteDataSourceImpl
    with ExceptionHandlerMixin
    implements PairingRemoteDataSource {
  final Dio _dio;

  PairingRemoteDataSourceImpl({required Dio dio}) : _dio = dio;

  @override
  Future<String> getOrCreateInviteCode(String userId) {
    return handleException(
      () async {
        try {
          final response = await _dio.post(
            ApiEndpoints.pairingGeneratePath,
            data: {
              'userId': userId,
              'forceNew': false,
            },
          );
          if (response.statusCode == 200 && response.data != null) {
            final code = response.data['inviteCode'] as String?;
            if (code != null && code.isNotEmpty) return code;
          }
        } on DioException catch (e) {
          // Fallback check to GET endpoint if POST returned 404/405
          if (e.response?.statusCode == 404 || e.response?.statusCode == 405) {
            try {
              final getResp = await _dio.get(
                '${ApiEndpoints.pairingCodePath}/$userId',
              );
              if (getResp.statusCode == 200 && getResp.data != null) {
                final code = getResp.data['inviteCode'] as String?;
                if (code != null && code.isNotEmpty) return code;
              }
            } catch (fallbackErr, st) {
              logError(fallbackErr, st, context: 'Pairing.getInviteFallback');
            }
          }
          rethrow;
        }
        throw const AppException(
          'Failed to obtain invite code. Please try again.',
        );
      },
      context: 'Pairing.getOrCreateInviteCode',
      fallbackMessage: 'Failed to obtain invite code. Please try again.',
    );
  }

  @override
  Future<String> generateNewInviteCode(String userId) {
    return handleException(
      () async {
        final response = await _dio.post(
          ApiEndpoints.pairingGeneratePath,
          data: {
            'userId': userId,
            'forceNew': true,
          },
        );
        if (response.statusCode == 200 && response.data != null) {
          final code = response.data['inviteCode'] as String?;
          if (code != null && code.isNotEmpty) return code;
        }
        throw const AppException(
          'Failed to regenerate invite code. Please try again.',
        );
      },
      context: 'Pairing.generateNewInviteCode',
      fallbackMessage: 'Failed to regenerate invite code. Please try again.',
    );
  }

  @override
  Future<CoupleSpace> pairWithCode({
    required String currentUserId,
    required String inviteCode,
  }) {
    return handleException(
      () async {
        final response = await _dio.post(
          ApiEndpoints.pairPath,
          data: {
            'currentUserId': currentUserId,
            'inviteCode': inviteCode.trim().toUpperCase(),
          },
        );
        if (response.statusCode == 200 && response.data != null) {
          return CoupleSpace.fromJson(
            Map<String, dynamic>.from(response.data as Map),
          );
        }
        throw const AppException('Pairing failed. Please try again.');
      },
      context: 'Pairing.pairWithCode',
      fallbackMessage: 'Pairing failed. Please try again.',
    );
  }

  @override
  Future<Map<String, dynamic>> checkPairingStatus(String userId) async {
    try {
      final response = await _dio.get(
        '${ApiEndpoints.pairingStatusPath}/$userId',
        options: Options(
          extra: {'disable_retry': true},
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e, stackTrace) {
      logError(e, stackTrace, context: 'Pairing.checkPairingStatus');
    }
    return {'isPaired': false};
  }

  @override
  Future<CoupleSpace?> getCoupleSpace(String coupleSpaceId) async {
    try {
      final response = await _dio.get(
        '${ApiEndpoints.baseUrl}/api/v1/pairing/space/$coupleSpaceId',
      );
      if (response.statusCode == 200 && response.data != null) {
        return CoupleSpace.fromJson(
          Map<String, dynamic>.from(response.data as Map),
        );
      }
    } catch (e, stackTrace) {
      logError(e, stackTrace, context: 'Pairing.getCoupleSpace');
    }
    return null;
  }

  @override
  Future<CoupleSummary> getCoupleSummary({
    required String coupleSpaceId,
    String? userId,
  }) {
    return handleException(
      () async {
        final response = await _dio.get(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.couplesPath}/$coupleSpaceId/summary',
          queryParameters: userId != null ? {'userId': userId} : null,
        );
        if (response.statusCode == 200 && response.data != null) {
          return CoupleSummary.fromJson(
            Map<String, dynamic>.from(response.data as Map),
          );
        }
        throw const AppException(
          'Failed to load couple summary. Please try again.',
        );
      },
      context: 'Pairing.getCoupleSummary',
      fallbackMessage: 'Failed to load couple summary. Please try again.',
    );
  }

  @override
  Future<CoupleSummary> updateAnniversaryDate({
    required String coupleSpaceId,
    required DateTime anniversaryDate,
  }) {
    return handleException(
      () async {
        final response = await _dio.put(
          '${ApiEndpoints.baseUrl}${ApiEndpoints.couplesPath}/$coupleSpaceId/anniversary',
          data: {
            'anniversaryDate': anniversaryDate.toUtc().toIso8601String(),
            'startDate': anniversaryDate.toUtc().toIso8601String(),
          },
        );
        if (response.statusCode == 200 && response.data != null) {
          return CoupleSummary.fromJson(
            Map<String, dynamic>.from(response.data as Map),
          );
        }
        throw const AppException('Failed to update anniversary date.');
      },
      context: 'Pairing.updateAnniversaryDate',
      fallbackMessage: 'Failed to update anniversary date.',
    );
  }

  @override
  Future<void> unpair(String coupleSpaceId) async {
    try {
      await _dio.post(
        ApiEndpoints.unpairPath,
        data: {'coupleSpaceId': coupleSpaceId},
      );
    } catch (e, stackTrace) {
      logError(e, stackTrace, context: 'Pairing.unpair');
    }
  }
}
