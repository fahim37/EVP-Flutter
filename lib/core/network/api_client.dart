// lib/core/network/api_client.dart

import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';

import 'package:flutter/foundation.dart';
import 'package:flutx_core/flutx_core.dart';

import 'constants/api_constants.dart';
import 'constants/key_constants.dart';
import 'dio_error_handler.dart';
import 'interceptor/custom_cache_interceptor.dart';
import 'models/base_response.dart';
import 'models/network_failure.dart';
import 'services/connectivity_service.dart';
import 'services/secure_store_services.dart';
import 'services/session_recovery_service.dart';

import '/core/network/models/network_success.dart';

class ApiClient {
  // Core services
  late final Dio _dio;
  CustomCacheInterceptor? _cacheInterceptor; // <- nullable & optional
  late final ConnectivityService _connectivityService;

  Future<bool>? _refreshInFlight;
  bool refreshSessionRejected = false;

  Future<bool> refreshSession() async {
    final refresh = _refreshInFlight ??= _refreshToken();
    try {
      return await refresh;
    } finally {
      if (identical(_refreshInFlight, refresh)) _refreshInFlight = null;
    }
  }

  // Singleton instance
  static final ApiClient _instance = ApiClient._internal();
  final SecureStoreServices _secureStoreServices = SecureStoreServices();

  factory ApiClient() => _instance;

  ApiClient._internal() {
    // Initialize Dio synchronously (always ready)
    _dio = Dio(
      BaseOptions(
        baseUrl: ApiConstants.baseDomain,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 30),
        sendTimeout: const Duration(seconds: 30),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    // Connectivity service instance
    _connectivityService = ConnectivityService.instance;
    _initConnectivity(); // fire-and-forget async init

    // OPTIONAL: enable cache if you want it
    // _cacheInterceptor = CustomCacheInterceptor(
    //   maxCacheAge: const Duration(minutes: 15),
    //   staleWhileRevalidate: const Duration(minutes: 5),
    //   maxCacheSize: 1000,
    //   maxMemorySize: 5 * 1024 * 1024, // 5MB
    //   excludedPaths: ['/auth/', '/payment/', '/user/profile'],
    // );
    //
    // _dio.interceptors.add(_cacheInterceptor!);
  }

  /// Async connectivity initialization (called once from constructor)
  Future<void> _initConnectivity() async {
    try {
      await _connectivityService.initialize();
    } catch (e) {
      if (kDebugMode) {
        DPrint.log("Using fallback connectivity: $e");
      }
      // You can optionally provide a fallback implementation here.
    }
  }

  /// Check connectivity before making requests
  Future<Either<NetworkFailure, void>> _checkConnectivity() async {
    if (!_connectivityService.isConnected) {
      // Try to wait for connection briefly
      try {
        await _connectivityService.waitForConnection(
          timeout: const Duration(seconds: 2),
        );
      } catch (e) {
        return const Left(NoInternetFailure());
      }
    }
    return const Right(null);
  }

  /// Refresh token method
  Future<bool> _refreshToken() async {
    refreshSessionRejected = false;
    try {
      final refreshToken = await _secureStoreServices.retrieveData(
        KeyConstants.refreshToken,
      );

      if (refreshToken == null) {
        refreshSessionRejected = true;
        return false;
      }

      final response = await _dio.post(
        ApiConstants.auth.refreshToken,
        data: {'refreshToken': refreshToken},
      );
      refreshSessionRejected = [400, 401, 403].contains(response.statusCode);

      final baseResponse = BaseResponse<Map<String, dynamic>>.fromJson(
        response.data,
        (json) => json,
      );

      if (baseResponse.success && baseResponse.data != null) {
        final newAccessToken = baseResponse.data!['accessToken'] as String;
        final newRefreshToken = baseResponse.data!['refreshToken'] as String;

        await _secureStoreServices.storeData(
          KeyConstants.accessToken,
          newAccessToken,
        );
        await _secureStoreServices.storeData(
          KeyConstants.refreshToken,
          newRefreshToken,
        );

        return true;
      }

      // Navigate to login screen - you'll need to implement this based on your navigation
      // Go.freshStartTo(LoginScreen());
      return false;
    } catch (e) {
      if (kDebugMode) DPrint.log("Refresh token error: $e");
      return false;
    }
  }

  /// Main request method using Either
  Future<Either<NetworkFailure, NetworkSuccess<T>>> _request<T>({
    required String method,
    required String endpoint,
    required T Function(dynamic) fromJsonT,
    dynamic data,
    FormData? fromData,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
    bool isFormData = false,
    bool hasRetried = false,
  }) async {
    final connectivityCheck = await _checkConnectivity();
    if (connectivityCheck.isLeft()) {
      // Try cache only if enabled
      if (method.toUpperCase() == 'GET' && _cacheInterceptor != null) {
        final cacheKey = _cacheInterceptor!.generateCacheKey(
          RequestOptions(
            path: endpoint,
            queryParameters: queryParameters,
            headers: options?.headers ?? {},
          ),
        );
        final cachedData = _cacheInterceptor!.getCachedData(cacheKey);
        if (cachedData != null) {
          if (kDebugMode) {
            DPrint.info(
              "🎯 Serving cached data for $endpoint due to no internet",
            );
          }
          return Right(
            NetworkSuccess<T>(
              data: fromJsonT(cachedData['data']),
              message: 'Served from cache due to no internet connection',
              statusCode:
                  _cacheInterceptor!.getCachedStatusCode(cacheKey) ?? 200,
            ),
          );
        }
      }

      return connectivityCheck.fold(
        (failure) => Left(failure),
        (_) => const Left(UnknownFailure(message: 'Connectivity check failed')),
      );
    }

    try {
      if (_refreshInFlight != null) await _refreshInFlight;

      options = await _addAuthHeader(options, endpoint);

      // Set headers for FormData if applicable
      if (isFormData) {
        options.headers ??= {};
        options.headers!.remove('Content-Type');
        options.headers!.addAll(ApiConstants.multipartHeaders);
        options.contentType = Headers.multipartFormDataContentType;
        options.headers![Headers.contentTypeHeader] =
            Headers.multipartFormDataContentType;
      }

      if (kDebugMode) {
        DPrint.log(
          "🛜 Api Endpoint -> $endpoint ${options.contentType} $method",
        );
        DPrint.log(
          "🛜 Request payload -> FormData: ${fromData != null}, "
          "Data type: ${data?.runtimeType}",
        );
      }

      final requestData = fromData ?? data;

      final response = await _dio.request(
        endpoint,
        data: requestData,
        queryParameters: queryParameters,
        options: options..method = method,
        cancelToken: cancelToken,
        onSendProgress: onSendProgress,
        onReceiveProgress: onReceiveProgress,
      );

      // validateStatus accepts 4xx responses, so handle expiry here, before
      // parsing BaseResponse (the old exception-only path never ran on 401).
      if (response.statusCode == 401 &&
          (options.headers?['Authorization'] != null || SessionRecoveryService.ownerId != null) &&
          endpoint != ApiConstants.auth.refreshToken) {
        if (!hasRetried) {
          final refreshed = await refreshSession();
          if (refreshed) {
            return await _request<T>(
              method: method,
              endpoint: endpoint,
              fromJsonT: fromJsonT,
              data: data is FormData ? data.clone() : data,
              fromData: fromData?.clone(),
              queryParameters: queryParameters,
              options: options,
              cancelToken: cancelToken,
              onSendProgress: onSendProgress,
              onReceiveProgress: onReceiveProgress,
              isFormData: isFormData,
              hasRetried: true,
            );
          }
        }
        if (!hasRetried && !refreshSessionRejected) {
          return const Left(
            ServerFailure(
              message: 'Unable to renew your session. Please try again.',
              statusCode: 503,
            ),
          );
        }
        unawaited(SessionRecoveryService.requireLogin());
        return const Left(
          UnauthorizedFailure(
            message: 'Your session has expired. Please sign in again.',
          ),
        );
      }

      if (kDebugMode) {
        DPrint.log("☁️  BASE Response -> status: ${response.statusCode}");
      }

      final baseResponse = BaseResponse<T>.fromJson(response.data, fromJsonT);
      if (!baseResponse.success) {
        return Left(
          ServerFailure(
            message: baseResponse.combinedErrorMessage,
            statusCode: response.statusCode ?? 400,
          ),
        );
      }

      // Handle null data gracefully
      final T responseData = baseResponse.data ?? fromJsonT(null);

      final message = baseResponse.message;
      final statusCode = response.statusCode ?? 0;

      return Right(
        NetworkSuccess<T>(
          data: responseData,
          message: message,
          statusCode: statusCode,
        ),
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 401 &&
          options?.headers?['Authorization'] != null) {
        if (!hasRetried && await refreshSession()) {
          return await _request<T>(
            method: method,
            endpoint: endpoint,
            fromJsonT: fromJsonT,
            data: data is FormData ? data.clone() : data,
            fromData: fromData?.clone(),
            queryParameters: queryParameters,
            options: options,
            cancelToken: cancelToken,
            onSendProgress: onSendProgress,
            onReceiveProgress: onReceiveProgress,
            isFormData: isFormData,
            hasRetried: true,
          );
        }
        if (hasRetried || refreshSessionRejected) {
          unawaited(SessionRecoveryService.requireLogin());
        }
      }
      return Left(_handleDioError(error));
    } catch (e) {
      if (kDebugMode) DPrint.log("Unexpected error: $e");
      return const Left(
        UnknownFailure(message: "An unexpected error occurred"),
      );
    }
  }

  /// HTTP Methods using Either
  Future<Either<NetworkFailure, NetworkSuccess<T>>> get<T>(
    String endpoint, {
    Map<String, dynamic>? queryParameters,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
    bool isFormData = false,
  }) => _request(
    method: 'GET',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    queryParameters: queryParameters,
    options: options,
    cancelToken: cancelToken,
    onReceiveProgress: onReceiveProgress,
    isFormData: isFormData,
  );

  Future<Either<NetworkFailure, NetworkSuccess<T>>> post<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    FormData? formData,
    bool isFormData = false,
  }) => _request(
    method: 'POST',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    data: data,
    options: options,
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    isFormData: isFormData,
    fromData: formData,
  );

  Future<Either<NetworkFailure, NetworkSuccess<T>>> patch<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) => _request(
    method: 'PATCH',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    data: data,
    options: options,
    cancelToken: cancelToken,
    fromData: formData,
    isFormData: isFormData,
  );

  Future<Either<NetworkFailure, NetworkSuccess<T>>> put<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) => _request(
    method: 'PUT',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    data: data,
    options: options,
    cancelToken: cancelToken,
    fromData: formData,
    isFormData: isFormData,
  );

  Future<Either<NetworkFailure, NetworkSuccess<T>>> delete<T>(
    String endpoint, {
    dynamic data,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    FormData? formData,
    bool isFormData = false,
  }) => _request(
    method: 'DELETE',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    data: data,
    options: options,
    cancelToken: cancelToken,
    fromData: formData,
    isFormData: isFormData,
  );

  Future<Either<NetworkFailure, NetworkSuccess<T>>> postFormData<T>(
    String endpoint, {
    required FormData formData,
    required T Function(dynamic) fromJsonT,
    Options? options,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
  }) => _request(
    method: 'POST',
    endpoint: endpoint,
    fromJsonT: fromJsonT,
    data: formData,
    options: options ?? Options(headers: ApiConstants.multipartHeaders),
    cancelToken: cancelToken,
    onSendProgress: onSendProgress,
    isFormData: true,
  );

  /// Helper Methods
  Future<Options> _addAuthHeader(Options? options, String endpoint) async {
    options ??= Options();

    final skipAuth = options.headers?['X-Skip-Auth'] == true;
    if (skipAuth) {
      options.headers?.remove('X-Skip-Auth');
      return options;
    }

    final accessToken = await _secureStoreServices.retrieveData(
      KeyConstants.accessToken,
    );

    if (kDebugMode) {
      DPrint.log(
        "Access token available: "
        "${accessToken != null && accessToken.trim().isNotEmpty}",
      );
    }

    if (accessToken != null && accessToken.trim().isNotEmpty) {
      options.headers ??= {};
      options.headers!['Authorization'] = 'Bearer $accessToken';
    } else if (endpoint != ApiConstants.auth.refreshToken) {
      final refreshToken = await _secureStoreServices.retrieveData(
        KeyConstants.refreshToken,
      );

      if (refreshToken != null &&
          refreshToken.trim().isNotEmpty &&
          await refreshSession()) {
        final refreshedAccessToken = await _secureStoreServices.retrieveData(
          KeyConstants.accessToken,
        );
        if (refreshedAccessToken != null &&
            refreshedAccessToken.trim().isNotEmpty) {
          options.headers ??= {};
          options.headers!['Authorization'] = 'Bearer $refreshedAccessToken';
        }
      }
    }
    if (kDebugMode) {
      DPrint.log(
        "Authorization header attached: "
        "${options.headers?.containsKey('Authorization') == true}",
      );
    }
    return options;
  }

  /// Updated error handling to return NetworkFailure instead of ApiResult
  NetworkFailure _handleDioError(DioException error) {
    if (kDebugMode) DPrint.log("** Dio Error: ${error.message}");

    // Check if we have a response with error details
    if (error.response != null) {
      try {
        final responseData = error.response?.data;
        if (responseData is Map) {
          if (responseData.containsKey('errorSources')) {
            final baseResponse = BaseResponse<void>.fromJson(
              responseData as Map<String, dynamic>,
              (json) {},
            );

            // Check if it's validation errors
            if (baseResponse.errorSources != null &&
                baseResponse.errorSources!.isNotEmpty) {
              return ValidationFailure(
                message: baseResponse.combinedErrorMessage,
                errors: baseResponse.errorSources!
                    .map((e) => e.message)
                    .toList(),
                statusCode: error.response?.statusCode ?? 400,
              );
            }

            return ServerFailure(
              message: baseResponse.combinedErrorMessage,
              statusCode: error.response?.statusCode ?? 400,
            );
          }
          if (responseData.containsKey('message')) {
            return ServerFailure(
              message: responseData['message'] as String,
              statusCode: error.response?.statusCode ?? 400,
            );
          }
        }
      } catch (e) {
        if (kDebugMode) DPrint.log("Error parsing error response: $e");
      }
    }

    // Handle specific error types
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutFailure(
          message: dioErrorToUserMessage(error),
          statusCode: error.response?.statusCode ?? 408,
        );

      case DioExceptionType.connectionError:
        return const ConnectionFailure(message: "No internet connection");

      default:
        if (error.response?.statusCode == 401) {
          return UnauthorizedFailure(
            message: dioErrorToUserMessage(error),
            statusCode: 401,
          );
        }

        return ServerFailure(
          message: dioErrorToUserMessage(error),
          statusCode: error.response?.statusCode ?? 0,
        );
    }
  }

  /// Get connectivity service instance
  ConnectivityService get connectivityService => _connectivityService;
}
