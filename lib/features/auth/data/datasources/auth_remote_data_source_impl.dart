import 'dart:io';
import 'package:dio/dio.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/core/storage/local_storage_service.dart';
import 'package:thae_nge_lay/features/auth/data/datasources/auth_otp_remote_service.dart';
import 'package:thae_nge_lay/features/auth/data/datasources/auth_profile_remote_service.dart';
import 'package:thae_nge_lay/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:thae_nge_lay/features/auth/domain/models/user_profile.dart';

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  final Dio _dio;
  final LocalStorageService _storage;
  final GoogleSignIn _googleSignIn;
  final AuthProfileRemoteService _profileService;
  final AuthOtpRemoteService _otpService;

  AuthRemoteDataSourceImpl({
    Dio? dio,
    LocalStorageService? storage,
    GoogleSignIn? googleSignIn,
  })  : _dio = dio ?? Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl)),
        _storage = storage ?? LocalStorageService(),
        _googleSignIn = googleSignIn ??
            GoogleSignIn(
              scopes: ['email', 'profile'],
            ),
        _profileService = AuthProfileRemoteService(
          dio ?? Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl)),
        ),
        _otpService = AuthOtpRemoteService(
          dio ?? Dio(BaseOptions(baseUrl: ApiEndpoints.baseUrl)),
          storage ?? LocalStorageService(),
        );

  @override
  Future<Map<String, dynamic>> sendEmailOtp(String email) async {
    try {
      return await _otpService.sendEmailOtp(email);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    } catch (e) {
      throw Exception('Failed to send verification code: $e');
    }
  }

  @override
  Future<({UserProfile user, bool isNewUser})> verifyEmailOtp({
    required String email,
    required String otp,
  }) async {
    try {
      return await _otpService.verifyEmailOtp(email: email, otp: otp);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    } catch (e) {
      throw Exception('Verification failed: $e');
    }
  }

  @override
  Future<Map<String, dynamic>> sendForgotPasswordOtp(String email) async {
    try {
      return await _otpService.sendForgotPasswordOtp(email);
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    } catch (e) {
      throw Exception('Failed to send verification code: $e');
    }
  }

  @override
  Future<void> resetPassword({
    required String email,
    required String otp,
    required String newPassword,
  }) async {
    try {
      await _otpService.resetPassword(
        email: email,
        otp: otp,
        newPassword: newPassword,
      );
    } on DioException catch (e) {
      throw Exception(_extractErrorMessage(e));
    } catch (e) {
      throw Exception('Failed to reset password: $e');
    }
  }

  @override
  Future<UserProfile> register({
    required String email,
    required String password,
    required String displayName,
    required String role,
    DateTime? birthday,
    File? avatarFile,
  }) async {
    final devId = _storage.getDeviceId();
    final devName = _storage.getDeviceName();
    final payload = {
      'email': email.trim().toLowerCase(),
      'password': password,
      'displayName': displayName.trim(),
      'role': role.toUpperCase(),
      'deviceId': devId,
      'deviceName': devName,
      if (birthday != null)
        'birthday': birthday.toIso8601String().substring(0, 10),
    };

    final response = await _dio.post(
      ApiEndpoints.authRegisterPath,
      data: payload,
    );

    final data = response.data as Map<String, dynamic>;
    final token = data['token'] as String?;
    if (token != null) {
      await _storage.setAuthToken(token);
    }

    final userJson = Map<String, dynamic>.from(data['user'] as Map);
    var user = UserProfile.fromJson(userJson);

    if (avatarFile != null) {
      final avatarUrl = await uploadAvatar(
        userId: user.id,
        avatarFile: avatarFile,
      );
      user = user.copyWith(photoUrl: avatarUrl);
    }

    return user;
  }

  @override
  Future<UserProfile> login({
    required String email,
    required String password,
    String? deviceId,
    String? deviceName,
  }) async {
    final devId = deviceId ?? _storage.getDeviceId();
    final devName = deviceName ?? _storage.getDeviceName();

    final payload = {
      'email': email.trim().toLowerCase(),
      'password': password,
      'deviceId': devId,
      'deviceName': devName,
    };

    final response = await _dio.post(
      ApiEndpoints.authLoginPath,
      data: payload,
    );

    final data = response.data as Map<String, dynamic>;

    // Handle single-device approval ticket interception
    if (data['requiresApproval'] == true && data['loginTicketId'] != null) {
      final ticketId = data['loginTicketId'] as String;
      return await _pollLoginTicketApproval(ticketId);
    }

    final token = data['token'] as String?;
    if (token != null) {
      await _storage.setAuthToken(token);
    }

    final userJson = Map<String, dynamic>.from(data['user'] as Map);
    return UserProfile.fromJson(userJson);
  }

  Future<UserProfile> _pollLoginTicketApproval(String ticketId) async {
    const int maxPolls = 60; // 60 * 1.5s = 90s
    for (int i = 0; i < maxPolls; i++) {
      await Future.delayed(const Duration(milliseconds: 1500));
      try {
        final res = await _dio.get(ApiEndpoints.authLoginTicketPath(ticketId));
        if (res.data is Map) {
          final resData = Map<String, dynamic>.from(res.data as Map);
          final status = resData['status']?.toString().toUpperCase();

          if (status == 'APPROVED') {
            final token = resData['token'] as String?;
            if (token != null) {
              await _storage.setAuthToken(token);
            }
            final userJson = Map<String, dynamic>.from(resData['user'] as Map);
            return UserProfile.fromJson(userJson);
          } else if (status == 'REJECTED') {
            throw Exception('Login permission was denied by your active primary device.');
          } else if (status == 'EXPIRED') {
            throw Exception('Login approval request timed out. Please try again.');
          }
        }
      } catch (e) {
        if (e.toString().contains('Login permission was denied') ||
            e.toString().contains('Login approval request timed out')) {
          rethrow;
        }
      }
    }
    throw Exception('Login approval request timed out. Please try again.');
  }

  @override
  Future<UserProfile> signInWithGoogle({
    String? role,
    DateTime? birthday,
  }) async {
    try {
      final googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        throw Exception('Google sign-in was cancelled.');
      }

      final payload = {
        'email': googleUser.email,
        'displayName': googleUser.displayName ?? 'My Love',
        'photoUrl': googleUser.photoUrl,
        'googleId': googleUser.id,
        'role': role ?? 'BOYFRIEND',
        if (birthday != null)
          'birthday': birthday.toIso8601String().substring(0, 10),
      };

      final response = await _dio.post(
        ApiEndpoints.authGooglePath,
        data: payload,
      );

      final data = response.data as Map<String, dynamic>;
      final token = data['token'] as String?;
      if (token != null) {
        await _storage.setAuthToken(token);
      }

      final userJson = Map<String, dynamic>.from(data['user'] as Map);
      return UserProfile.fromJson(userJson);
    } catch (e) {
      rethrow;
    }
  }

  @override
  Future<String> uploadAvatar({
    required String userId,
    required File avatarFile,
  }) =>
      _profileService.uploadAvatar(userId: userId, avatarFile: avatarFile);

  @override
  Future<String> uploadCoverPhoto({
    required String coupleSpaceId,
    required File coverFile,
  }) =>
      _profileService.uploadCoverPhoto(
          coupleSpaceId: coupleSpaceId, coverFile: coverFile);

  @override
  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    String? role,
    DateTime? birthday,
    String? avatarUrl,
    DateTime? anniversaryDate,
  }) =>
      _profileService.updateProfile(
        userId: userId,
        displayName: displayName,
        role: role,
        birthday: birthday,
        avatarUrl: avatarUrl,
        anniversaryDate: anniversaryDate,
      );

  @override
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {}
    await _storage.setAuthToken(null);
  }

  String _extractErrorMessage(DioException e) {
    if (e.response?.data is Map) {
      final map = e.response!.data as Map;
      final msg = map['message'] ?? map['error'];
      if (msg != null && msg.toString().trim().isNotEmpty) {
        return msg.toString().trim();
      }
    }
    return e.message ?? 'Network error';
  }
}
