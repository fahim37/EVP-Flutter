import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/search_correction_notice.dart';
import 'package:giveandtake/core/network/constants/api_constants.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/network_result.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/job_listing/data/models/job_listing_response_model.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/domain/repo/job_listing_repository.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_jobs_usecase.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/all_jobs_controller.dart';
import 'package:giveandtake/features/job_listing/presentation/controller/job_listing_controller.dart';
import 'package:giveandtake/features/search/data/models/people_search_result.dart';

/// Answers like the server: "maneger" is corrected, anything else finds nothing.
class _Jobs implements JobListingRepository {
  final searches = <String?>[];
  bool fail = false;
  Completer<void>? gate;

  @override
  NetworkResult<JobListingResponseModel> getJobs({
    int page = 1,
    int limit = 10,
    String? search,
  }) async {
    searches.add(search);
    if (search != null) await gate?.future;
    if (fail) return const Left(ConnectionFailure(message: 'Offline'));
    final found = search == null || search == 'maneger' || search == 'manager';
    return Right(
      ServerSuccess(
        data: JobListingResponseModel(
          meta: null,
          jobs: [
            if (found)
              JobModel.fromJson({
                '_id': 'job-1',
                'title': 'Project Manager',
                'location': 'London',
              }),
          ],
          correctedQuery: search == 'maneger' ? 'manager' : '',
        ),
        message: 'OK',
        statusCode: 200,
      ),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

Future<void> _settle() =>
    Future<void>.delayed(const Duration(milliseconds: 450));

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _Jobs repo;
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
    Get.put<AuthStorageService>(AuthStorageService());
    repo = _Jobs();
  });
  tearDown(() async => Get.reset());

  Future<JobListingController> listing() async {
    final controller = Get.put(
      JobListingController(getJobsUseCase: GetJobsUseCase(repo)),
    );
    await Future<void>.delayed(Duration.zero);
    expect(controller.filteredJobs, hasLength(1));
    return controller;
  }

  test('job answers carry the corrected spelling, also from old servers', () {
    expect(
      JobListingResponseModel.fromJson({
        'jobs': [],
        'correctedQuery': 'manager',
      }).correctedQuery,
      'manager',
    );
    for (final old in [
      {'jobs': []},
      {'jobs': [], 'correctedQuery': null},
      [],
      null,
    ]) {
      expect(JobListingResponseModel.fromJson(old).correctedQuery, '');
    }
  });

  test('people answers are read in the new and the old shape', () {
    final user = {'_id': 'u1', 'name': 'Jonathan', 'role': 'candidate'};
    final current = PeopleSearchResult.fromJson({
      'users': [user],
      'correctedQuery': 'jonathan',
    });
    expect(current.users.single.name, 'Jonathan');
    expect(current.correctedQuery, 'jonathan');

    final old = PeopleSearchResult.fromJson([user, null]);
    expect(old.users.single.name, 'Jonathan');
    expect(old.correctedQuery, '');
    expect(PeopleSearchResult.fromJson(null).users, isEmpty);
  });

  test('people search asks for the correction and encodes the text', () {
    final uri = Uri.parse(ApiConstants.search.people('R&D lead'));
    expect(uri.queryParameters, {'q': 'R&D lead', 'correction': '1'});
  });

  test('Home list: a match on the phone never asks the server', () async {
    final controller = await listing();
    controller.updateSearchQuery('manager');
    await _settle();
    expect(controller.filteredJobs, hasLength(1));
    expect(repo.searches, [null]);
  });

  test('Home list: a typo is corrected by the server', () async {
    final controller = await listing();
    for (final typed in ['man', 'mane', 'maneg', 'manege', 'maneger']) {
      controller.updateSearchQuery(typed);
    }
    expect(controller.isSearching.value, isTrue);
    await _settle();
    expect(repo.searches, [null, 'maneger'], reason: 'one request, not five');
    expect(controller.filteredJobs.single['title'], 'Project Manager');
    expect(controller.correctedQuery.value, 'manager');
    expect(controller.isSearching.value, isFalse);

    // A background refresh keeps the corrected results on screen.
    await controller.fetchJobs(showLoading: false);
    expect(controller.filteredJobs, hasLength(1));
    expect(controller.isSearching.value, isFalse);
    await _settle();
    expect(controller.correctedQuery.value, 'manager');

    controller.updateSearchQuery('');
    expect(controller.correctedQuery.value, '');
    expect(controller.filteredJobs, hasLength(1));
  });

  test('Home list: a late answer never replaces a newer search', () async {
    final controller = await listing();
    repo.gate = Completer<void>();
    controller.updateSearchQuery('maneger');
    await _settle();
    controller.updateSearchQuery('');
    repo.gate!.complete();
    await Future<void>.delayed(Duration.zero);
    expect(controller.correctedQuery.value, '');
    expect(controller.isSearching.value, isFalse);
  });

  test('Home list: no results and no connection both end the search', () async {
    final controller = await listing();
    controller.updateSearchQuery('plumber');
    await _settle();
    expect(controller.filteredJobs, isEmpty);
    expect(controller.isSearching.value, isFalse);
    repo.fail = true;
    controller.updateSearchQuery('maneger');
    await _settle();
    expect(controller.filteredJobs, isEmpty);
    expect(controller.isSearching.value, isFalse);
  });

  test('Browse Jobs shows the correction and drops it afterwards', () async {
    final controller = Get.put(AllJobsController(GetJobsUseCase(repo)));
    await Future<void>.delayed(Duration.zero);
    controller.searchText.value = 'maneger';
    await controller.fetchJobs(isRefresh: true);
    expect(controller.correctedQuery.value, 'manager');
    await controller.refreshVisibleJobs();
    expect(controller.correctedQuery.value, 'manager');
    controller.searchText.value = 'manager';
    await controller.fetchJobs(isRefresh: true);
    expect(controller.correctedQuery.value, '');
  });

  testWidgets('the notice names both spellings, or is not there', (
    tester,
  ) async {
    Future<void> show(String corrected) => tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SearchCorrectionNotice(
            query: 'maneger ',
            correctedQuery: corrected,
          ),
        ),
      ),
    );
    await show('manager');
    expect(
      find.text('Showing results for “manager”. Nothing matched “maneger”.'),
      findsOneWidget,
    );
    await show('');
    expect(tester.getSize(find.byType(SearchCorrectionNotice)).height, 0);
  });
}
