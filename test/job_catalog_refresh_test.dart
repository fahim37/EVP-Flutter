import 'dart:async';
import 'package:dio/dio.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/core/services/job_catalog_updates.dart';
import 'package:giveandtake/features/job_listing/data/models/job_listing_response_model.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/domain/repo/job_listing_repository.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_jobs_usecase.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/all_jobs_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/job_listing_controller.dart';
import 'package:giveandtake/features/company/data/model/seach_all_user_response_model.dart';
import 'package:giveandtake/features/search/domain/repo/search_repository.dart';
import 'package:giveandtake/features/search/presentation/controller/search_controller.dart';

class _Search implements SearchRepository {
  final _Jobs jobs;
  _Search(this.jobs);
  @override
  NetworkResult<JobListingResponseModel> searchJobs({
    required String title,
    int page = 1,
    int limit = 10,
  }) => jobs.getJobs(page: page, limit: limit, search: title);
  @override
  NetworkResult<List<SeachAllUserResponseModel>> searchPeople(
    String q, {
    CancelToken? cancelToken,
  }) async =>
      const Right(ServerSuccess(data: [], message: 'OK', statusCode: 200));
}

class _Store extends AuthStorageService {
  @override
  Future<String?> getAccessToken() async => 'test';
  @override
  Future<String?> getUserRole() async => 'candidate';
}

class _Jobs implements JobListingRepository {
  int count = 1;
  bool fail = false;
  final pages = <int>[];
  Completer<void>? gate;
  @override
  NetworkResult<JobListingResponseModel> getJobs({
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    pages.add(page);
    if (gate != null) await gate!.future;
    if (fail) return const Left(ConnectionFailure(message: 'Offline'));
    return Right(
      ServerSuccess(
        data: JobListingResponseModel(
          meta: MetaModel(
            currentPage: page,
            totalPages: 2,
            totalItems: 2,
            itemsPerPage: 1,
          ),
          jobs: [
            JobModel.fromJson({
              '_id': 'job-$page',
              'title': 'Engineer',
              'counter': count,
              'location': 'Dhaka',
              'employement_Type': 'full-time',
            }),
          ],
        ),
        message: 'OK',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() {
    Get.testMode = true;
    Get.put<AuthStorageService>(_Store());
  });
  tearDown(() {
    Get.reset();
  });
  test(
    'search refresh subscriptions survive clearing and typing queries; stale refreshes cannot replace a newer search',
    () async {
      final repo = _Jobs();
      final controller = Get.put(GlobalSearchController(_Search(repo)));
      controller.query.value = 'Engineer';
      controller.resultsScreenActive = true;
      await controller.fetchJobs(isRefresh: true);
      repo.count = 2;
      controller.query.value = '';
      await Future<void>.delayed(const Duration(milliseconds: 350));
      controller.query.value = 'Engineer';
      await Future<void>.delayed(const Duration(milliseconds: 350));
      expect(controller.jobs.single.counter, 2);
      repo.count = 3;
      JobCatalogUpdates.applicationSaved();
      await Future<void>.delayed(Duration.zero);
      expect(controller.jobs.single.counter, 3);
      expect(controller.query.value, 'Engineer');
      repo.gate = Completer<void>();
      final refresh = controller.refreshVisibleJobs();
      controller.query.value = 'A different role';
      repo.gate!.complete();
      await refresh;
      expect(controller.jobs.single.counter, 3);
    },
  );
  test(
    'all-jobs refresh preserves loaded pages and filters; failures preserve prior data',
    () async {
      final repo = _Jobs();
      final controller = Get.put(AllJobsController(GetJobsUseCase(repo)));
      await Future<void>.delayed(Duration.zero);
      controller.searchText.value = 'Engineer';
      controller.currentPage.value = 2;
      await controller.fetchJobs();
      expect(controller.jobList.map((job) => job.id), ['job-1', 'job-2']);
      repo.count = 2;
      await controller.refreshVisibleJobs();
      expect(controller.jobList.map((job) => job.counter), [2, 2]);
      expect(controller.currentPage.value, 2);
      expect(controller.searchText.value, 'Engineer');
      repo.fail = true;
      await controller.refreshVisibleJobs();
      expect(controller.jobList.map((job) => job.counter), [2, 2]);
      expect(controller.isLoading.value, false);
    },
  );
  test(
    'successful application signals refetch; no speculative count increment during a delayed response',
    () async {
      final repo = _Jobs();
      final controller = Get.put(AllJobsController(GetJobsUseCase(repo)));
      await Future<void>.delayed(Duration.zero);
      expect(controller.jobList.single.counter, 1);
      repo.count = 2;
      repo.gate = Completer<void>();
      JobCatalogUpdates.applicationSaved();
      await Future<void>.delayed(Duration.zero);
      expect(controller.jobList.single.counter, 1);
      repo.gate!.complete();
      await Future<void>.delayed(Duration.zero);
      expect(controller.jobList.single.counter, 2);
    },
  );
  test(
    'lightweight listing retains filters across refresh and refreshes on resume',
    () async {
      final repo = _Jobs();
      final controller = Get.put(
        JobListingController(getJobsUseCase: GetJobsUseCase(repo)),
      );
      await Future<void>.delayed(Duration.zero);
      controller.searchQuery.value = 'Engineer';
      controller.selectedLocation.value = 'Dhaka';
      repo.count = 3;
      controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
      await Future<void>.delayed(Duration.zero);
      expect(controller.filteredJobs.single['applicantCount'], 3);
      expect(controller.searchQuery.value, 'Engineer');
      expect(controller.selectedLocation.value, 'Dhaka');
    },
  );
}
