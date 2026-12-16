import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/network_result.dart';
import '../models/chatbot_response.dart';

class ChatbotRepository {
  final ApiClient _apiClient;

  ChatbotRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  NetworkResult<ChatbotResponse> ask({
    required String question,
    required String currency,
    List<Map<String, String>> history = const [],
  }) {
    return _apiClient.post<ChatbotResponse>(
      ApiConstants.chatbot.chat,
      data: {
        'question': question,
        'cards': true,
        'currency': currency,
        if (history.isNotEmpty) 'history': history,
      },
      // The web chatbot is public. Avoid attempting token refresh for guests.
      options: Options(
        headers: {'X-Skip-Auth': true},
        receiveTimeout: const Duration(seconds: 60),
      ),
      fromJsonT: ChatbotResponse.fromJson,
    );
  }
}
