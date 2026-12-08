import 'dart:io';
import 'package:dio/dio.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';
import 'package:thae_nge_lay/features/auth/domain/models/user_profile.dart';

class AuthProfileRemoteService {
  final Dio _dio;

  AuthProfileRemoteService(this._dio);

  Future<String> uploadAvatar({
    required String userId,
    required File avatarFile,
  }) async {
    final fileName = avatarFile.path.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        avatarFile.path,
        filename: fileName,
      ),
    });

    final response = await _dio.post(
      '${ApiEndpoints.usersPath}/$userId/avatar',
      data: formData,
    );

    final data = response.data as Map<String, dynamic>;
    return data['avatarUrl'] as String;
  }

  Future<String> uploadCoverPhoto({
    required String coupleSpaceId,
    required File coverFile,
  }) async {
    final fileName = coverFile.path.split('/').last;
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        coverFile.path,
        filename: fileName,
      ),
    });

    final response = await _dio.post(
      '${ApiEndpoints.couplesPath}/$coupleSpaceId/cover-photo',
      data: formData,
    );

    final data = response.data as Map<String, dynamic>;
    return data['coverPhotoUrl'] as String;
  }

  Future<UserProfile> updateProfile({
    required String userId,
    required String displayName,
    String? role,
    DateTime? birthday,
    String? avatarUrl,
    DateTime? anniversaryDate,
  }) async {
    final payload = {
      'displayName': displayName,
      if (role != null) 'role': role,
      if (birthday != null)
        'birthday': birthday.toIso8601String().substring(0, 10),
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      if (anniversaryDate != null)
        'anniversaryDate': anniversaryDate.toUtc().toIso8601String(),
    };

    final response = await _dio.put(
      '${ApiEndpoints.usersPath}/$userId',
      data: payload,
    );

    final data = response.data as Map<String, dynamic>;
    return UserProfile.fromJson(data);
  }
}
