class ChatbotResponse {
  final String answer;
  final String? thoughtSignature;

  const ChatbotResponse({required this.answer, this.thoughtSignature});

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
    );
  }
}
