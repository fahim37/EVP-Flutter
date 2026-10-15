import 'dart:async';
import 'package:dio/dio.dart';
import '../api_client.dart';
import '../constants/key_constants.dart';
import '../services/secure_store_services.dart';
import '../services/session_recovery_service.dart';

class SessionRecoveryInterceptor extends Interceptor {
  SessionRecoveryInterceptor(this.dio);
  final Dio dio;

  @override
  void onError(DioException error, ErrorInterceptorHandler handler) async {
    final request = error.requestOptions;
    if (error.response?.statusCode != 401 ||
        request.headers['Authorization'] == null) {
      handler.next(error);
      return;
    }
    final api = ApiClient();
    if (request.extra['sessionRetried'] != true && await api.refreshSession()) {
      request.extra['sessionRetried'] = true;
      final token = await SecureStoreServices().retrieveData(
        KeyConstants.accessToken,
      );
      request.headers['Authorization'] = 'Bearer $token';
      if (request.data is FormData) {
        request.data = (request.data as FormData).clone();
      }
      try {
        handler.resolve(await dio.fetch(request));
      } on DioException catch (failure) {
        handler.next(failure);
      }
      return;
    }
    if (request.extra['sessionRetried'] == true || api.refreshSessionRejected) {
      unawaited(SessionRecoveryService.requireLogin());
    }
    handler.next(error);
  }
}
