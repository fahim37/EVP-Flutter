import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/company/data/model/company_applicant_list_response_model.dart';
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_details_controller.dart';
import 'package:giveandtake/features/company/presentation/screen/applicant_lists_screen.dart';
import 'package:giveandtake/features/company/presentation/screen/candidate_details_screen.dart';

const _email = 'a.very.long.applicant.address@example-hospital.test';

// No slug, so the details screen doesn't request the public profile.
final _applicant = ApplicantListResponseModel.fromJson({
  '_id': 'app',
  'jobId': 'job',
  'status': 'shortlisted',
  'userId': {'_id': '', 'name': 'Jane Doe', 'email': _email},
  'createdAt': '2026-10-18T00:00:00Z',
});

class _Auth extends AuthStorageService {
  @override
  Future<String?> getAccessToken() async => 'token';
  @override
  Future<String?> getRefreshToken() async => 'token';
  @override
  Future<String?> getUserRole() async => 'recruiter';
}

class _Repository implements CompanyRepository {
  @override
  NetworkResult<List<ApplicantListResponseModel>> applicantJob(
    String jobId, {
    int limit = 20,
  }) async =>
      Right<NetworkFailure, NetworkSuccess<List<ApplicantListResponseModel>>>(
        NetworkSuccess(data: [_applicant], message: '', statusCode: 200),
      );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    Get.put<AuthStorageService>(_Auth());
    Get.put(CompanyDetailsController(_Repository(), _Auth()));
  });
  tearDown(Get.reset);

  for (final (name, screen) in [
    ('list', const CompanyApplicantsListScreen(jobId: 'job')),
    ('details', CandidateDetailsScreen(applicant: _applicant)),
  ]) {
    testWidgets('the applicant $name shows their email on a small phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(GetMaterialApp(home: screen));
      await tester.pumpAndSettle();
      expect(find.text(_email), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
