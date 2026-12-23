/// Structured error categories used across exception handling and UI dialogs.
enum AppErrorType {
  noInternet,
  timeout,
  unauthorized,
  forbidden,
  notFound,
  serverError,
  badRequest,
  cancelled,
  formatError,
  unknown,
}

/// Base application exception carrying a clean, user-friendly [message]
/// and structured [type] for UI presentation.
class AppException implements Exception {
  final String message;
  final AppErrorType type;
  final int? statusCode;
  final String? code;
  final Object? originalError;

  const AppException(
    this.message, {
    this.type = AppErrorType.unknown,
    this.statusCode,
    this.code,
    this.originalError,
  });

  @override
  String toString() => message;
}

/// Exception thrown when no network connection is available.
class NetworkException extends AppException {
  const NetworkException([
    super.message =
        'No internet connection. Please check your network and try again.',
    Object? originalError,
  ]) : super(
          type: AppErrorType.noInternet,
          code: 'NETWORK_ERROR',
          originalError: originalError,
        );
}

/// Exception thrown when a request times out.
class TimeoutAppException extends AppException {
  const TimeoutAppException([
    super.message = 'Connection timed out. Please try again.',
    Object? originalError,
  ]) : super(
          type: AppErrorType.timeout,
          code: 'TIMEOUT',
          originalError: originalError,
        );
}

/// Exception thrown for server-side or bad HTTP responses.
class ServerException extends AppException {
  const ServerException(
    super.message, {
    super.type = AppErrorType.serverError,
    super.statusCode,
    super.originalError,
  }) : super(code: 'SERVER_ERROR');
}

/// Exception thrown when authentication/session validation fails (401/403).
class UnauthorizedException extends AppException {
  const UnauthorizedException([
    super.message = 'Session expired. Please sign in again.',
    int? statusCode = 401,
    Object? originalError,
  ]) : super(
          type: statusCode == 403
              ? AppErrorType.forbidden
              : AppErrorType.unauthorized,
          statusCode: statusCode,
          code: 'UNAUTHORIZED',
          originalError: originalError,
        );
}
