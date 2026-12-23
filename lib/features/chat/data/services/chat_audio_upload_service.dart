import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:http_parser/http_parser.dart';
import 'package:thae_nge_lay/core/errors/exception_handler_mixin.dart';
import 'package:thae_nge_lay/core/network/api_client.dart';

/// Helper service for uploading audio recording files to the backend server.
class ChatAudioUploadService with ExceptionHandlerMixin {
  final Dio _dio;

  ChatAudioUploadService({required Dio dio}) : _dio = dio;

  Future<String> uploadAudio({
    required String audioPath,
    required String coupleSpaceId,
  }) async {
    String resolvedRemotePath = audioPath;
    final localFile = File(
      audioPath.startsWith('file://')
          ? audioPath.replaceFirst('file://', '')
          : audioPath,
    );

    if (await localFile.exists()) {
      try {
        final fileName = localFile.path.split(Platform.pathSeparator).last;
        final formData = FormData.fromMap({
          'file': await MultipartFile.fromFile(
            localFile.path,
            filename: fileName,
            contentType: MediaType('audio', 'm4a'),
          ),
          'coupleSpaceId': coupleSpaceId,
        });

        final uploadResp = await _dio.post(
          ApiEndpoints.chatVoiceUploadPath,
          data: formData,
        );

        if (uploadResp.statusCode == 200 && uploadResp.data is Map) {
          final data = uploadResp.data as Map;
          final uploadedUrl = data['audioUrl'] ?? data['audioPath'];
          if (uploadedUrl != null && uploadedUrl.toString().isNotEmpty) {
            resolvedRemotePath = uploadedUrl.toString();
            debugPrint(
              '[Chat Voice Upload] Audio uploaded to backend: $resolvedRemotePath',
            );
            // Clean up temporary recording file after confirmed upload
            try {
              if (await localFile.exists()) {
                await localFile.delete();
              }
            } catch (e, stackTrace) {
              logError(e, stackTrace, context: 'ChatAudioUpload.deleteTemp');
            }
          }
        }
      } catch (uploadErr, stackTrace) {
        logError(uploadErr, stackTrace, context: 'ChatAudioUpload.uploadAudio');
      }
    }
    return resolvedRemotePath;
  }
}
