import 'chatbot_card.dart';

class ChatbotResponse {
  final String answer;
  final String? thoughtSignature;
  final List<ChatbotCard> cards;

  const ChatbotResponse({
    required this.answer,
    this.thoughtSignature,
    this.cards = const [],
  });

  factory ChatbotResponse.fromJson(dynamic json) {
    if (json is! Map) {
      return const ChatbotResponse(answer: '');
    }

    final answer = json['answer'];
    final thoughtSignature = json['thoughtSignature'];
    return ChatbotResponse(
      answer: answer is String ? answer.trim() : '',
      thoughtSignature:
          thoughtSignature is String && thoughtSignature.trim().isNotEmpty
          ? thoughtSignature.trim()
          : null,
      cards: ChatbotCard.listFromJson(json['cards']),
    );
  }
}
