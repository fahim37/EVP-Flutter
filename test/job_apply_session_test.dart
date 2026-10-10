import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/auth/domain/repo/auth_repo.dart';
import 'package:giveandtake/features/auth/presentation/controller/auth_controller.dart';
import 'package:giveandtake/features/auth/presentation/screens/login_screen.dart';
import 'package:giveandtake/features/job_listing/data/models/job_listing_response_model.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/data/repo/job_fit_repository.dart';
import 'package:giveandtake/features/job_listing/domain/repo/job_listing_repository.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_jobs_usecase.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/all_jobs_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/controllers/applied_job_status_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/screens/all_jobs_screen.dart';

class _Jobs implements JobListingRepository {
  @override
  NetworkResult<JobListingResponseModel> getJobs({
    int page = 1,
    int limit = 10,
    String? search,
  }) async => Right(
    ServerSuccess(
      data: JobListingResponseModel(
        meta: null,
        jobs: [
          JobModel.fromJson({
            '_id': 'job-1',
            'title': 'Test role',
            'location': 'London',
            'adminApprove': true,
            'jobApprove': 'approved',
          }),
        ],
      ),
      message: 'OK',
      statusCode: 200,
    ),
  );

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Applied extends GetxController implements AppliedJobStatusController {
  @override
  final appliedJobIds = <String>[].obs;
  @override
  final isLoading = false.obs;
  @override
  bool isApplied(String? jobId) => appliedJobIds.contains(jobId);
  @override
  Future<void> refresh() async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Fit implements JobFitRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _AuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _DelayedRoleStorage extends AuthStorageService {
  final reads = <Completer<String?>>[];
  @override
  Future<String?> getUserRole() {
    final read = Completer<String?>();
    reads.add(read);
    return read.future;
  }
}

Future<void> _login(AuthStorageService storage, String role) =>
    storage.storeAuthData(
      accessToken: 'test-token',
      refreshToken: 'test-refresh',
      userId: 'test-user',
      userRole: role,
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() async => Get.reset());

  Future<AllJobsController> mountJobs(
    WidgetTester tester,
    AuthStorageService storage,
  ) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    Get.put<AuthStorageService>(storage, permanent: true);
    Get.put<AppliedJobStatusController>(_Applied(), permanent: true);
    Get.put<JobFitRepository>(_Fit(), permanent: true);
    final controller = Get.put(
      AllJobsController(GetJobsUseCase(_Jobs())),
      permanent: true,
    );
    await tester.pumpWidget(const GetMaterialApp(home: AllJobsScreen()));
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('candidate sees Apply on the first screen load', (tester) async {
    final storage = AuthStorageService();
    await _login(storage, 'candidate');
    await mountJobs(tester, storage);
    expect(find.text('Apply'), findsOneWidget);
  });

  testWidgets('the open list follows account changes without a job reload', (
    tester,
  ) async {
    final storage = AuthStorageService();
    await _login(storage, 'recruiter');
    final controller = await mountJobs(tester, storage);
    expect(find.text('Apply'), findsNothing);

    await _login(storage, 'candidate');
    await tester.pumpAndSettle();
    expect(controller.isCandidate, isTrue);
    expect(find.text('Apply'), findsOneWidget);

    final applied = Get.find<AppliedJobStatusController>();
    applied.appliedJobIds.add('job-1');
    await tester.pumpAndSettle();
    expect(find.text('Applied'), findsOneWidget);

    await _login(storage, 'company');
    await tester.pumpAndSettle();
    expect(find.text('Apply'), findsNothing);
    expect(find.text('Applied'), findsNothing);

    await storage.clearAuthData();
    await tester.pumpAndSettle();
    expect(find.text('Apply'), findsOneWidget);
    final button = tester.widget<OutlinedButton>(
      find.widgetWithText(OutlinedButton, 'Apply'),
    );
    expect(button.onPressed, isNotNull);
  });

  testWidgets('a guest tapping Apply opens the login screen', (tester) async {
    final storage = AuthStorageService();
    await mountJobs(tester, storage);
    Get.put(AuthController(_AuthRepo(), storage), permanent: true);
    await tester.tap(find.text('Apply'));
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsOneWidget);
  });

  test(
    'an older asynchronous role read cannot overwrite a new login',
    () async {
      final storage = _DelayedRoleStorage();
      await _login(storage, 'recruiter');
      final controller = Get.put(
        AllJobsController(GetJobsUseCase(_Jobs()), authStorageService: storage),
      );
      await Future<void>.delayed(Duration.zero);
      expect(storage.reads, hasLength(1));
      await _login(storage, 'candidate');
      await Future<void>.delayed(Duration.zero);
      expect(storage.reads, hasLength(2));
      storage.reads.last.complete('candidate');
      await Future<void>.delayed(Duration.zero);
      storage.reads.first.complete('recruiter');
      await Future<void>.delayed(Duration.zero);
      expect(controller.role.value, 'candidate');
      expect(controller.canApply, isTrue);
    },
  );
}
