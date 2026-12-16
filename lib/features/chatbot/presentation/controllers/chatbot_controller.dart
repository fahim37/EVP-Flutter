import 'dart:ui';

import 'package:get/get.dart';

import '../../data/models/chatbot_card.dart';
import '../../data/repositories/chatbot_repository.dart';

enum ChatbotMessageSender { assistant, user }

class ChatbotMessage {
  final String id;
  final String text;
  final ChatbotMessageSender sender;
  final DateTime timestamp;
  final String? thoughtSignature;
  final bool includeInHistory;
  final List<ChatbotCard> cards;

  const ChatbotMessage({
    required this.id,
    required this.text,
    required this.sender,
    required this.timestamp,
    this.thoughtSignature,
    this.includeInHistory = true,
    this.cards = const [],
  });

  Map<String, String> toHistoryJson() => {
    'role': sender == ChatbotMessageSender.user ? 'user' : 'assistant',
    // The bot only remembers text, so list the jobs it showed.
    'content': [
      text,
      for (final card in cards.whereType<ChatbotJobsCard>())
        for (final (index, job) in card.jobs.indexed)
          '${index + 1}. ${job.summary}',
    ].join('\n'),
    if (thoughtSignature != null) 'thoughtSignature': thoughtSignature!,
  };
}

class ChatbotController extends GetxController {
  ChatbotController(this._repository);

  final ChatbotRepository _repository;

  final messages = <ChatbotMessage>[
    ChatbotMessage(
      id: 'initial',
      text:
          "Hi there! Ask me anything about Elevator Video Pitch© and I'll guide you.",
      sender: ChatbotMessageSender.assistant,
      timestamp: DateTime.now(),
      includeInHistory: false,
    ),
  ].obs;
  final isLoading = false.obs;
  final errorMessage = RxnString();
  final currency = chatbotCurrency(
    PlatformDispatcher.instance.locale.countryCode,
  );

  Future<void> sendMessage(String rawQuestion) async {
    final question = rawQuestion.trim();
    if (question.isEmpty || isLoading.value) return;

    final history = messages
        .where((message) => message.includeInHistory)
        .map((message) => message.toHistoryJson())
        .toList(growable: false);

    messages.add(
      ChatbotMessage(
        id: '${DateTime.now().microsecondsSinceEpoch}-user',
        text: question,
        sender: ChatbotMessageSender.user,
        timestamp: DateTime.now(),
      ),
    );
    isLoading.value = true;
    errorMessage.value = null;

    final result = await _repository.ask(
      question: question,
      currency: currency,
      history: history,
    );
    result.fold(
      (failure) {
        errorMessage.value = failure.message;
        messages.add(
          ChatbotMessage(
            id: '${DateTime.now().microsecondsSinceEpoch}-error',
            text:
                "Sorry, I'm having trouble connecting right now. Please try again shortly.",
            sender: ChatbotMessageSender.assistant,
            timestamp: DateTime.now(),
            includeInHistory: false,
          ),
        );
      },
      (success) {
        final answer = success.data.answer.isNotEmpty
            ? success.data.answer
            : "I'm not sure about that yet, but I'm learning more every day!";
        messages.add(
          ChatbotMessage(
            id: '${DateTime.now().microsecondsSinceEpoch}-assistant',
            text: answer,
            sender: ChatbotMessageSender.assistant,
            timestamp: DateTime.now(),
            thoughtSignature: success.data.thoughtSignature,
            cards: success.data.cards,
          ),
        );
      },
    );

    isLoading.value = false;
  }
}
