import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/features/chatbot/data/models/chatbot_card.dart';
import 'package:giveandtake/features/chatbot/data/models/chatbot_response.dart';
import 'package:giveandtake/features/chatbot/data/repositories/chatbot_repository.dart';
import 'package:giveandtake/features/chatbot/presentation/controllers/chatbot_controller.dart';
import 'package:giveandtake/features/chatbot/presentation/widgets/chatbot_navigation.dart';
import 'package:giveandtake/features/chatbot/presentation/widgets/chatbot_overlay.dart';

const _plans = {
  'type': 'plans',
  'audience': 'candidate',
  'href': '/user-pricing',
  'plans': [
    {
      'title': 'Basic Plan',
      'price': 0,
      'features': ['30-second pitch'],
    },
    {
      'title': 'Premium One-Month Plan',
      'price': 6.99,
      'valid': 'PayAsYouGo',
      'localPrices': {'GBP': 6.49},
      'features': ['60-second pitch'],
    },
  ],
};
const _jobs = {
  'type': 'jobs',
  'matched': true,
  'total': 5,
  'href': '/alljobs',
  'jobs': [
    {
      'id': 'job1',
      'title': 'Staff Nurse',
      'company': 'Acme Care',
      'location': 'London',
      'employmentType': 'full-time',
      'locationType': 'onsite',
      'salary': '£35,000',
    },
  ],
};

class _Repository implements ChatbotRepository {
  final histories = <List<Map<String, String>>>[];
  List<Object?> cards = [_jobs];

  @override
  NetworkResult<ChatbotResponse> ask({
    required String question,
    required String currency,
    List<Map<String, String>> history = const [],
  }) async {
    histories.add(history);
    return Right(
      NetworkSuccess(
        data: ChatbotResponse.fromJson({
          'answer': 'Here they are.',
          'cards': cards,
        }),
        message: '',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  late _Repository repository;

  setUp(() {
    repository = _Repository();
    Get.put(ChatbotController(repository));
  });
  tearDown(Get.reset);

  Future<void> ask(WidgetTester tester, String question) async {
    await tester.enterText(find.byType(TextField), question);
    await tester.pump();
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
  }

  Future<void> openChat(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      GetMaterialApp(
        getPages: [
          GetPage(
            name: '/alljobs/:id',
            page: () => Scaffold(body: Text('JOB ${Get.parameters['id']}')),
          ),
        ],
        builder: (context, child) => ChatbotOverlay(child: child!),
        home: const Scaffold(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.chat_bubble_outline_rounded));
    await tester.pumpAndSettle();
  }

  test('reads known cards and skips anything else', () {
    final cards = ChatbotCard.listFromJson([
      _plans,
      _jobs,
      {'type': 'page', 'href': '/faq', 'title': 'FAQ'},
      {..._plans, 'audience': 'company'},
      {..._jobs, 'jobs': []},
      {'type': 'future'},
      null,
    ]);
    expect(cards.map((card) => card.runtimeType), [
      ChatbotPlansCard,
      ChatbotJobsCard,
      ChatbotPageCard,
    ]);
    expect(ChatbotCard.listFromJson(null), isEmpty);
    expect(ChatbotResponse.fromJson({'answer': 'Hi'}).cards, isEmpty);
  });

  test('prices use the phone region, and dollars when there is no price', () {
    final plan = (ChatbotCard.fromJson(_plans)! as ChatbotPlansCard).plans;
    expect(plan[0].priceLabel('GBP'), 'Free');
    expect(plan[1].priceLabel(chatbotCurrency('GB')), '£6.49');
    expect(plan[1].priceLabel(chatbotCurrency('CA')), r'$6.99');
    expect(chatbotCurrency('DE'), 'EUR');
    expect(chatbotCurrency(null), 'USD');
  });

  test('each account type only gets its own screens', () {
    expect(chatbotScreen('/user-pricing', 'candidate'), isNotNull);
    expect(chatbotScreen('/user-pricing', 'recruiter'), isNull);
    expect(chatbotScreen('/add-job', 'candidate'), isNull);
    expect(chatbotScreen('/recruiter-dashboard', 'company'), isNotNull);
    expect(chatbotScreen('/admin', 'candidate'), isNull);
  });

  testWidgets('a job card opens the job, and follow-ups know what was shown', (
    tester,
  ) async {
    await openChat(tester);
    await ask(tester, 'nurse jobs');
    expect(find.text('5 jobs found'), findsOneWidget);
    expect(find.text('£35,000'), findsOneWidget);
    await ask(tester, 'and the first one?');
    expect(
      repository.histories.last.last['content'],
      'Here they are.\n1. Staff Nurse, Acme Care, London, £35,000',
    );
    await tester.tap(find.text('Staff Nurse').last);
    await tester.pumpAndSettle();
    expect(find.text('JOB job1'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a tall card still shows the start of the answer', (
    tester,
  ) async {
    repository.cards = [_plans, _jobs];
    await openChat(tester);
    await ask(tester, 'prices and jobs');
    expect(tester.takeException(), isNull);
    final answer = tester.getRect(find.text('Here they are.'));
    final list = tester.getRect(find.byType(ListView));
    expect(answer.top, greaterThanOrEqualTo(list.top - 1));
    expect(answer.bottom, lessThan(list.bottom));
  });
}
