import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:thae_nge_lay/core/errors/app_exception.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';

/// Centralized exception parser, mapper, and logger for the entire application.
class GlobalExceptionHandler {
  GlobalExceptionHandler._();

  static const String defaultErrorMessage =
      'Something went wrong. Please try again.';
  static const String noInternetMessage =
      'No internet connection. Please check your network and try again.';
  static const String socketErrorMessage = 'No internet connection.';
  static const String connectionTimeoutMessage =
      'Connection timed out. Please try again.';
  static const String requestTimeoutMessage =
      'Request timed out. Please try again.';
  static const String cancelledMessage = 'Request was cancelled.';
  static const String invalidFormatMessage = 'Invalid data format received.';
  static const String badCertificateMessage =
      'Secure connection failed. Please check your network settings.';
  static const String unknownDioMessage =
      'Unable to reach the server. Please check your connection and try again.';

  /// Normalizes any exception/error object into a clean, user-friendly message.
  static String parseError(Object error, {String? fallbackMessage}) {
    return toAppException(error, fallbackMessage: fallbackMessage).message;
  }

  /// Converts any exception/error into a typed [AppException] carrying both
  /// a user-friendly [AppException.message] and structured [AppErrorType].
  static AppException toAppException(
    Object error, {
    String? fallbackMessage,
  }) {
    final fallback = fallbackMessage ?? defaultErrorMessage;

    if (error is AppException) {
      final msg = error.message.trim().isNotEmpty ? error.message.trim() : fallback;
      final inferredType = error.type == AppErrorType.unknown
          ? inferTypeFromMessage(msg)
          : error.type;
      if (msg == error.message && inferredType == error.type) {
        return error;
      }
      return AppException(
        msg,
        type: inferredType,
        statusCode: error.statusCode,
        code: error.code,
        originalError: error.originalError ?? error,
      );
    }

    if (error is Failure) {
      final rawMsg = error.message;
      final msg = (rawMsg != null && rawMsg.trim().isNotEmpty)
          ? rawMsg.trim()
          : fallback;
      return AppException(
        msg,
        type: inferTypeFromFailure(error, msg),
        originalError: error,
      );
    }

    if (error is DioException) {
      return _parseDioToAppException(error, fallbackMessage: fallback);
    }

    if (error is SocketException) {
      return NetworkException(socketErrorMessage, error);
    }

    if (error is TimeoutException) {
      return TimeoutAppException(requestTimeoutMessage, error);
    }

    if (error is FormatException) {
      return AppException(
        invalidFormatMessage,
        type: AppErrorType.formatError,
        originalError: error,
      );
    }

    if (error is String && error.trim().isNotEmpty) {
      final trimmed = error.trim();
      return AppException(
        trimmed,
        type: inferTypeFromMessage(trimmed),
        originalError: error,
      );
    }

    return AppException(
      fallback,
      type: AppErrorType.unknown,
      originalError: error,
    );
  }

  /// Infers an [AppErrorType] from a [Failure] union and its message.
  static AppErrorType inferTypeFromFailure(Failure failure, [String? message]) {
    final msg = message ?? failure.message ?? '';
    final keywordType = inferTypeFromMessage(msg);
    if (keywordType != AppErrorType.unknown) {
      return keywordType;
    }
    return failure.maybeWhen(
      network: (_) => AppErrorType.noInternet,
      auth: (_) => AppErrorType.unauthorized,
      permission: (_) => AppErrorType.forbidden,
      server: (_) => AppErrorType.serverError,
      orElse: () => AppErrorType.unknown,
    );
  }

  /// Keyword fallback to classify plain error strings into [AppErrorType].
  static AppErrorType inferTypeFromMessage(String message) {
    final lower = message.toLowerCase();
    if (lower.isEmpty) return AppErrorType.unknown;

    if (lower.contains('no internet') ||
        lower.contains('network connection') ||
        lower.contains('offline') ||
        lower.contains('socket') ||
        lower.contains('unable to reach the server') ||
        lower.contains('unreachable') ||
        lower.contains('failed host lookup')) {
      return AppErrorType.noInternet;
    }

    if (lower.contains('timed out') ||
        lower.contains('timeout') ||
        lower.contains('deadline exceeded')) {
      return AppErrorType.timeout;
    }

    if (lower.contains('session expired') ||
        lower.contains('unauthorized') ||
        lower.contains('unauthenticated') ||
        lower.contains('sign in again') ||
        lower.contains('invalid credentials') ||
        lower.contains('incorrect password')) {
      return AppErrorType.unauthorized;
    }

    if (lower.contains('access denied') ||
        lower.contains('forbidden') ||
        lower.contains('permission')) {
      return AppErrorType.forbidden;
    }

    if (lower.contains('not found') || lower.contains('no account found')) {
      return AppErrorType.notFound;
    }

    if (lower.contains('cancelled') || lower.contains('canceled')) {
      return AppErrorType.cancelled;
    }

    if (lower.contains('invalid data format') ||
        lower.contains('format exception') ||
        lower.contains('malformed')) {
      return AppErrorType.formatError;
    }

    if (lower.contains('bad request') ||
        lower.contains('invalid') ||
        lower.contains('must be') ||
        lower.contains('please enter') ||
        lower.contains('please check')) {
      return AppErrorType.badRequest;
    }

    if (lower.contains('server error') ||
        lower.contains('internal server') ||
        lower.contains('service unavailable') ||
        lower.contains('bad gateway')) {
      return AppErrorType.serverError;
    }

    return AppErrorType.unknown;
  }

  /// Converts any exception/error into a domain [Failure].
  static Failure toFailure(
    Object error, {
    Failure Function(String message)? factory,
    String? fallbackMessage,
  }) {
    final appException = toAppException(error, fallbackMessage: fallbackMessage);
    final message = appException.message;

    if (factory != null) {
      return factory(message);
    }

    if (error is Failure) {
      return error;
    }

    switch (appException.type) {
      case AppErrorType.noInternet:
      case AppErrorType.timeout:
        return Failure.network(message);
      case AppErrorType.unauthorized:
      case AppErrorType.forbidden:
        return Failure.auth(message);
      case AppErrorType.notFound:
      case AppErrorType.serverError:
      case AppErrorType.badRequest:
        return Failure.server(message);
      case AppErrorType.cancelled:
      case AppErrorType.formatError:
      case AppErrorType.unknown:
        return Failure.unexpected(message);
    }
  }

  /// Extracts a human-readable error message from a server response body,
  /// ignoring empty strings and raw HTML error pages.
  static String? extractServerMessage(dynamic data) {
    if (data == null) return null;

    if (data is Map) {
      final candidate = data['message'] ?? data['error'] ?? data['detail'];
      if (candidate is String && candidate.trim().isNotEmpty) {
        return candidate.trim();
      }
      final errors = data['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        if (first is String && first.trim().isNotEmpty) {
          return first.trim();
        }
        if (first is Map && first['message'] is String) {
          final msg = (first['message'] as String).trim();
          if (msg.isNotEmpty) return msg;
        }
      } else if (errors is Map && errors.isNotEmpty) {
        final firstVal = errors.values.first;
        if (firstVal is String && firstVal.trim().isNotEmpty) {
          return firstVal.trim();
        }
      }
      return null;
    }

    if (data is String) {
      final trimmed = data.trim();
      if (trimmed.isEmpty) return null;
      // Avoid dumping raw HTML pages (e.g., proxy 502/503 pages) to users
      if (trimmed.startsWith('<!DOCTYPE') ||
          trimmed.startsWith('<html') ||
          trimmed.startsWith('<HTML')) {
        return null;
      }
      return trimmed;
    }

    return null;
  }

  /// Centralized error logger for uncaught Flutter/platform errors and caught exceptions.
  static void logError(
    Object error,
    StackTrace? stackTrace, {
    String? context,
  }) {
    final prefix = context != null && context.isNotEmpty ? '[$context] ' : '';
    if (kDebugMode) {
      debugPrint('============ GlobalExceptionHandler ============');
      debugPrint('$prefix Error: $error');
      if (stackTrace != null) {
        debugPrint('$prefix StackTrace:\n$stackTrace');
      }
      debugPrint('================================================');
    } else {
      debugPrint('$prefix Unhandled error: ${error.runtimeType}');
    }
  }

  static AppException _parseDioToAppException(
    DioException error, {
    required String fallbackMessage,
  }) {
    final statusCode = error.response?.statusCode;

    if (error.error is SocketException) {
      return NetworkException(noInternetMessage, error);
    }

    switch (error.type) {
      case DioExceptionType.connectionError:
        return NetworkException(noInternetMessage, error);
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return TimeoutAppException(connectionTimeoutMessage, error);
      case DioExceptionType.badResponse:
        final serverMsg = extractServerMessage(error.response?.data);
        final mappedType = _mapStatusCodeToType(statusCode);
        final resolvedMsg =
            serverMsg ?? _mapStatusCodeToMessage(statusCode, fallbackMessage);
        if (mappedType == AppErrorType.unauthorized ||
            mappedType == AppErrorType.forbidden) {
          return UnauthorizedException(resolvedMsg, statusCode, error);
        }
        return ServerException(
          resolvedMsg,
          type: mappedType,
          statusCode: statusCode,
          originalError: error,
        );
      case DioExceptionType.cancel:
        return AppException(
          cancelledMessage,
          type: AppErrorType.cancelled,
          originalError: error,
        );
      case DioExceptionType.badCertificate:
        return AppException(
          badCertificateMessage,
          type: AppErrorType.serverError,
          originalError: error,
        );
      case DioExceptionType.unknown:
        if (error.error is TimeoutException) {
          return TimeoutAppException(requestTimeoutMessage, error);
        }
        if (error.error is FormatException) {
          return AppException(
            invalidFormatMessage,
            type: AppErrorType.formatError,
            originalError: error,
          );
        }
        return AppException(
          unknownDioMessage,
          type: AppErrorType.noInternet,
          originalError: error,
        );
    }
  }

  static AppErrorType _mapStatusCodeToType(int? statusCode) {
    if (statusCode == null) return AppErrorType.unknown;
    if (statusCode >= 500) return AppErrorType.serverError;
    switch (statusCode) {
      case 400:
      case 409:
      case 422:
      case 429:
        return AppErrorType.badRequest;
      case 401:
        return AppErrorType.unauthorized;
      case 403:
        return AppErrorType.forbidden;
      case 404:
        return AppErrorType.notFound;
      case 408:
        return AppErrorType.timeout;
      default:
        return AppErrorType.unknown;
    }
  }

  static String _mapStatusCodeToMessage(
    int? statusCode,
    String fallbackMessage,
  ) {
    if (statusCode == null) return fallbackMessage;
    if (statusCode >= 500) {
      return 'Server error occurred. Please try again later.';
    }
    switch (statusCode) {
      case 400:
        return 'Bad request. Please check your input and try again.';
      case 401:
        return 'Session expired. Please sign in again.';
      case 403:
        return 'Access denied. You do not have permission to perform this action.';
      case 404:
        return 'Resource not found.';
      case 408:
        return requestTimeoutMessage;
      case 409:
        return 'Conflict occurred. Please refresh and try again.';
      case 422:
        return 'Please check your input and try again.';
      case 429:
        return 'Too many requests. Please wait a moment and try again.';
      default:
        return fallbackMessage;
    }
  }
}
