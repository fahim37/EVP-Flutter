import 'dart:async';
import 'package:http/http.dart' as http;
import 'api_client.dart';
import 'constants/key_constants.dart';
import 'services/secure_store_services.dart';
import 'services/session_recovery_service.dart';

/// Buffer a form once so a rejected token can be refreshed and safely retried.
Future<http.StreamedResponse> sendAuthenticated(
  http.BaseRequest request,
) async {
  final bytes = await request.finalize().toBytes();
  Future<http.StreamedResponse> send() async {
    final copy = http.Request(request.method, request.url)
      ..followRedirects = request.followRedirects
      ..maxRedirects = request.maxRedirects
      ..persistentConnection = request.persistentConnection
      ..bodyBytes = bytes
      ..headers.addAll(request.headers);
    final token = await SecureStoreServices().retrieveData(
      KeyConstants.accessToken,
    );
    if (token != null) copy.headers['Authorization'] = 'Bearer $token';
    final client = http.Client();
    try {
      final response = await client.send(copy);
      return http.StreamedResponse(
        response.stream.transform(
          StreamTransformer.fromHandlers(
            handleDone: (sink) {
              client.close();
              sink.close();
            },
          ),
        ),
        response.statusCode,
        headers: response.headers,
        request: response.request,
        reasonPhrase: response.reasonPhrase,
        isRedirect: response.isRedirect,
      );
    } catch (_) {
      client.close();
      rethrow;
    }
  }

  var response = await send();
  if (response.statusCode == 401) {
    final api = ApiClient();
    if (await api.refreshSession()) {
      await response.stream.drain<void>();
      response = await send();
      if (response.statusCode == 401) {
        unawaited(SessionRecoveryService.requireLogin());
      }
    } else if (api.refreshSessionRejected) {
      unawaited(SessionRecoveryService.requireLogin());
    }
  }
  return response;
}
