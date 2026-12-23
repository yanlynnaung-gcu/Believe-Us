import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:thae_nge_lay/core/errors/app_exception.dart';
import 'package:thae_nge_lay/core/errors/failure.dart';
import 'package:thae_nge_lay/core/errors/global_exception_handler.dart';
import 'package:thae_nge_lay/core/widgets/app_error_dialog.dart';

export 'package:thae_nge_lay/core/errors/app_exception.dart';
export 'package:thae_nge_lay/core/errors/global_exception_handler.dart';
export 'package:thae_nge_lay/core/widgets/app_error_dialog.dart';

/// Reusable mixin providing standardized exception handling, error parsing,
/// logging, [Either] mapping, and error dialog presentation across
/// repositories, services, and controllers.
mixin ExceptionHandlerMixin {
  /// Parses any caught error into a clean, user-friendly message.
  String parseError(Object error, {String? fallbackMessage}) {
    return GlobalExceptionHandler.parseError(
      error,
      fallbackMessage: fallbackMessage,
    );
  }

  /// Maps any caught error into a domain [Failure].
  Failure mapToFailure(
    Object error, {
    Failure Function(String message)? factory,
    String? fallbackMessage,
  }) {
    return GlobalExceptionHandler.toFailure(
      error,
      factory: factory,
      fallbackMessage: fallbackMessage,
    );
  }

  Future<void> showErrorDialog(
    BuildContext context,
    Object error, {
    String? title,
    VoidCallback? onRetry,
    String? dismissLabel,
    String? retryLabel,
    bool barrierDismissible = true,
  }) {
    return AppErrorDialog.show(
      context,
      error,
      title: title,
      onRetry: onRetry,
      dismissLabel: dismissLabel,
      retryLabel: retryLabel,
      barrierDismissible: barrierDismissible,
    );
  }

  /// Executes [action], logs any thrown error via [GlobalExceptionHandler],
  /// and rethrows a normalized [AppException] with a user-friendly message.
  Future<T> handleException<T>(
    Future<T> Function() action, {
    String? context,
    String? fallbackMessage,
  }) async {
    try {
      return await action();
    } catch (error, stackTrace) {
      GlobalExceptionHandler.logError(error, stackTrace, context: context);
      throw GlobalExceptionHandler.toAppException(
        error,
        fallbackMessage: fallbackMessage,
      );
    }
  }

  /// Executes [action], logs any thrown error via [GlobalExceptionHandler],
  /// and returns an [Either] with a normalized [Failure] on error.
  Future<Either<Failure, T>> handleEither<T>(
    Future<T> Function() action, {
    Failure Function(String message)? failureFactory,
    String? context,
    String? fallbackMessage,
  }) async {
    try {
      final result = await action();
      return Right(result);
    } catch (error, stackTrace) {
      GlobalExceptionHandler.logError(error, stackTrace, context: context);
      return Left(
        GlobalExceptionHandler.toFailure(
          error,
          factory: failureFactory,
          fallbackMessage: fallbackMessage,
        ),
      );
    }
  }

  /// Logs an error through the centralized [GlobalExceptionHandler].
  void logError(Object error, StackTrace? stackTrace, {String? context}) {
    GlobalExceptionHandler.logError(error, stackTrace, context: context);
  }
}
