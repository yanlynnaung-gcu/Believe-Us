import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ErrorHandlingInterceptor extends Interceptor {
  @override
  Future<void> onResponse(
    Response response,
    ResponseInterceptorHandler handler,
  ) async {
    debugPrint("============ Response Start ===================");
    debugPrint("============ Request URL    => ${response.requestOptions.uri}");
    debugPrint("============ Response Data  => ${response.data}");
    debugPrint("============ Response End   ===================");

    handler.next(response);
  }

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) {
    debugPrint("============ API Error Start ===================");
    debugPrint("============ Error URL       => ${err.requestOptions.uri}");
    debugPrint("============ Error Status    => ${err.response?.statusCode}");
    debugPrint("============ Error Message   => ${err.message}");
    debugPrint("============ API Error End   ===================");

    handler.next(err);
  }
}
