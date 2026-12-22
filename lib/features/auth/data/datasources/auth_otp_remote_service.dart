import 'package:dio/dio.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';
import 'package:thae_nge_lay/features/auth/domain/models/user_profile.dart';

class AuthOtpRemoteService {
  final Dio _dio;
  final LocalStorageService _storage;
  final Future<UserProfile> Function(String ticketId)? _onApprovalRequired;

  AuthOtpRemoteService(
    this._dio,
    this._storage, {
    Future<UserProfile> Function(String ticketId)? onApprovalRequired,
  }) : _onApprovalRequired = onApprovalRequired;

  Future<Map<String, dynamic>> sendEmailOtp(String email) async {
    final response = await _dio.post(
      ApiEndpoints.authEmailSendOtpPath,
      data: {'email': email.trim().toLowerCase()},
    );
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return {'message': 'Verification code sent.'};
  }

  Future<({UserProfile user, bool isNewUser})> verifyEmailOtp({
    required String email,
    required String otp,
  }) async {
    final response = await _dio.post(
      ApiEndpoints.authEmailVerifyOtpPath,
      data: {
        'email': email.trim().toLowerCase(),
        'otp': otp.trim(),
        'deviceId': _storage.getDeviceId(),
        'deviceName': _storage.getDeviceName(),
      },
    );

    final data = response.data as Map<String, dynamic>;

    if (data['requiresApproval'] == true &&
        data['loginTicketId'] != null &&
        _onApprovalRequired != null) {
      final approvedUser = await _onApprovalRequired(
        data['loginTicketId'] as String,
      );
      return (user: approvedUser, isNewUser: false);
    }

    final token = data['token'] as String?;
    if (token != null) {
      await _storage.setAuthToken(token);
    }

    final isNewUser = data['isNewUser'] == true;
    final userJson = Map<String, dynamic>.from(data['user'] as Map);
    final user = UserProfile.fromJson(userJson);

    return (user: user, isNewUser: isNewUser);
  }

  Future<Map<String, dynamic>> sendForgotPasswordOtp(String email) async {
    final response = await _dio.post(
      ApiEndpoints.authForgotPasswordSendOtpPath,
      data: {'email': email.trim().toLowerCase()},
    );
    if (response.data is Map) {
      return Map<String, dynamic>.from(response.data as Map);
    }
    return {'message': 'Verification code sent.'};
  }

  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    await _dio.post(
      ApiEndpoints.authResetPasswordPath,
      data: {
        'email': email.trim().toLowerCase(),
        'otp': otp.trim(),
        'newPassword': newPassword,
      },
    );
  }
}
