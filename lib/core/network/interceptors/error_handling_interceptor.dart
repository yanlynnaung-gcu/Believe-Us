import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:thae_nge_lay/core/errors/global_exception_handler.dart';

class ErrorHandlingInterceptor extends Interceptor {
  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    if (kDebugMode) {
      debugPrint("============ Response Start ===================");
      debugPrint("============ Request URL    => ${response.requestOptions.uri}");
      debugPrint("============ Response Data  => ${response.data}");
      debugPrint("============ Response End   ===================");
    }

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    final normalizedMessage = GlobalExceptionHandler.parseError(err);

    if (kDebugMode) {
      debugPrint("============ API Error Start ===================");
      debugPrint("============ Error URL       => ${err.requestOptions.uri}");
      debugPrint("============ Error Status    => ${err.response?.statusCode}");
      debugPrint("============ Error Message   => $normalizedMessage");
      debugPrint("============ API Error End   ===================");
    }

    GlobalExceptionHandler.logError(
      err,
      err.stackTrace,
      context: 'API ${err.requestOptions.method} ${err.requestOptions.path}',
    );

    handler.next(err);
  }
}
