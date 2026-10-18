import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/constants/key_constants.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/company/data/model/company_applicant_list_response_model.dart';
import 'package:giveandtake/features/company/data/model/status_update_response_model.dart';
import 'package:giveandtake/features/company/domain/repo/company_repo.dart';
import 'package:giveandtake/features/company/presentation/controller/company_details_controller.dart';
import 'package:giveandtake/features/company/presentation/screen/applicant_lists_screen.dart';
import 'package:giveandtake/features/profile_dasboard/data/models/applied_jobs_response_model.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/controller/applied_jobs_controller.dart';
import 'package:giveandtake/features/profile_dasboard/presentation/screens/job_history.dart';

class _Auth extends AuthStorageService {
  @override
  Future<String?> getUserId() async => 'manager';
}

class _Repository implements CompanyRepository {
  String applicationStatus = 'pending';
  Map<String, dynamic>? request;
  @override
  NetworkResult<StatusUpdateResponseModel> status(
    String id,
    Map<String, dynamic> data,
  ) async {
    request = data;
    applicationStatus = data['status'] as String;
    return Right(
      NetworkSuccess(
        data: StatusUpdateResponseModel.fromJson({
          '_id': id,
          'status': applicationStatus,
          'jobId': {'_id': 'job', 'title': 'Engineer'},
          'userId': {
            '_id': 'candidate',
            'name': 'Alex Candidate',
            'email': 'alex@example.test',
          },
        }),
        message: 'Application status updated',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Company extends CompanyDetailsController {
  final _Repository repository;
  _Company(this.repository) : super(repository, _Auth());
  @override
  Future<void> fetchApplicantList() async {
    venue.clear();
    venue.add(
      ApplicantListResponseModel.fromJson({
        '_id': 'application',
        'jobId': 'job',
        'status': repository.applicationStatus,
        'userId': {'_id': 'candidate', 'name': 'Alex Candidate'},
        'createdAt': '2026-10-18T00:00:00Z',
      }),
    );
    setLoading(false);
  }

  @override
  Future<void> fetchResume(String id) async {}
}

class _History extends AppliedJobsController {
  @override
  Future<void> fetchUserApplications(String userId, {int page = 1}) async {
    applications.clear();
    applications.addAll(
      ['rejected', 'unsuccessful'].map(
        (status) => ApplicationModel.fromJson({
          '_id': status,
          'status': status,
          'createdAt': '2026-10-18T00:00:00Z',
          'jobId': {
            'title': 'Engineer',
            'companyId': {'cname': 'Company'},
          },
        }),
      ),
    );
  }
}

void main() {
  setUp(() {
    Get.testMode = true;
  });
  tearDown(() => Get.reset());
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    testWidgets(
      'applicant action and success message use Unsuccessful on $platform',
      (tester) async {
        final repository = _Repository();
        Get.put<CompanyDetailsController>(_Company(repository));
        await tester.pumpWidget(
          GetMaterialApp(
            theme: ThemeData(platform: platform),
            home: const CompanyApplicantsListScreen(jobId: 'job'),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Status: Application received'), findsOneWidget);
        await tester.tap(find.text('Unsuccessful'));
        await tester.pumpAndSettle();
        expect(repository.request!['status'], 'rejected');
        expect(find.text('Status: Unsuccessful'), findsOneWidget);
        expect(find.text('Status updated to Unsuccessful'), findsOneWidget);
        expect(find.textContaining('Rejected'), findsNothing);
        expect(find.textContaining('rejected'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
    testWidgets('candidate history uses Unsuccessful on $platform', (
      tester,
    ) async {
      FlutterSecureStorage.setMockInitialValues({
        KeyConstants.userId: 'candidate',
      });
      Get.put<AppliedJobsController>(_History());
      await tester.pumpWidget(
        GetMaterialApp(
          theme: ThemeData(platform: platform),
          home: const JobHistoryScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Unsuccessful'), findsNWidgets(2));
      expect(find.text('Rejected'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
