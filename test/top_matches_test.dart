import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/company/data/model/company_applicant_list_response_model.dart';
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_details_controller.dart';
import 'package:giveandtake/features/company/presentation/screen/applicant_lists_screen.dart';

Map<String, dynamic> _json(int i, {bool top = false, String mode = 'ai'}) => {
  '_id': 'app$i',
  'jobId': 'job',
  'status': 'pending',
  'userId': {'_id': 'user$i', 'name': 'Person $i'},
  'createdAt': '2026-10-18T00:00:00Z',
  if (top)
    'match': {
      'rank': i + 1,
      'score': 91.4,
      'matchedKeywords': ['Registered Nurse', 'Wound care'],
      'missingKeywords': ['Triage'],
      'mode': mode,
      'totalApplicants': 120,
    },
};

class _Auth extends AuthStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
  @override
  Future<String?> getRefreshToken() async => 'token';
}

class _Repository implements CompanyRepository {
  final limits = <int>[];
  String mode = 'ai';
  Completer<void>? topGate;

  NetworkSuccess<List<ApplicantListResponseModel>> _ok(
    Iterable<Map<String, dynamic>> items,
  ) => NetworkSuccess(
    data: items.map(ApplicantListResponseModel.fromJson).toList(),
    message: '',
    statusCode: 200,
  );

  @override
  NetworkResult<List<ApplicantListResponseModel>> applicantJob(
    String jobId, {
    int limit = 20,
  }) async {
    limits.add(limit);
    return Right(_ok(List.generate(limit.clamp(0, 27), _json)));
  }

  @override
  NetworkResult<List<ApplicantListResponseModel>> topMatches(
    String jobId,
  ) async {
    await topGate?.future;
    return Right(_ok([_json(0, top: true, mode: mode)]));
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Repository repository;
  late CompanyDetailsController controller;

  setUp(() {
    repository = _Repository();
    controller = Get.put(CompanyDetailsController(repository, _Auth()));
  });
  tearDown(Get.reset);

  test('applicants parse with and without match details', () {
    expect(ApplicantListResponseModel.fromJson(_json(0)).match, isNull);
    final match = ApplicantListResponseModel.fromJson(
      _json(0, top: true, mode: 'limited'),
    ).match!;
    expect((match.rank, match.score, match.isLimited), (1, 91, true));
    expect(match.missingKeywords, ['Triage']);
  });

  test('all applicants can be loaded past the first page', () async {
    await controller.openApplicants('job', topMatches: false);
    expect(controller.venue.length, 20);
    expect(controller.hasMoreApplicants.value, isTrue);
    await controller.loadMoreApplicants();
    expect(controller.venue.length, 27);
    expect(controller.hasMoreApplicants.value, isFalse);
    await controller.fetchApplicantList();
    expect(repository.limits, [20, 40, 40]);
  });

  test('a slow ranking does not replace the list opened after it', () async {
    repository.topGate = Completer();
    final slow = controller.openApplicants('job', topMatches: true);
    await controller.openApplicants('job', topMatches: false);
    repository.topGate!.complete();
    await slow;
    expect(controller.venue.length, 20);
    expect(controller.isLoading.value, isFalse);
  });

  testWidgets('the screen switches between ranked and all applicants', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository.mode = 'limited';
    await tester.pumpWidget(
      const GetMaterialApp(
        home: CompanyApplicantsListScreen(jobId: 'job', showTopMatches: true),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('1. Person 0'), findsOneWidget);
    expect(find.text('91% match'), findsOneWidget);
    expect(find.textContaining('top 1 of 120 candidates'), findsOneWidget);
    expect(find.text('Wound care'), findsOneWidget);
    expect(find.text('Not in profile: Triage'), findsOneWidget);
    expect(find.textContaining('AI matching is limited'), findsOneWidget);

    await tester.tap(find.text('All applicants'));
    await tester.pumpAndSettle();
    expect(find.text('Person 0'), findsOneWidget);
    expect(find.textContaining('% match'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
