import 'dart:async';

import 'package:flutter/widgets.dart';
import '../../../../core/services/job_catalog_updates.dart';
import 'package:get/get.dart';
import 'package:giveandtake/features/job_listing/data/models/job_model.dart';
import 'package:giveandtake/features/job_listing/domain/usecases/get_jobs_usecase.dart';
import 'package:giveandtake/features/job_listing/presentation/screens/job_details_screen.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';

class JobListingController extends GetxController with WidgetsBindingObserver {
  final GetJobsUseCase _getJobsUseCase;

  JobListingController({required GetJobsUseCase getJobsUseCase})
    : _getJobsUseCase = getJobsUseCase;

  // Observable variables
  final RxList<Map<String, dynamic>> jobs = <Map<String, dynamic>>[].obs;
  final RxList<Map<String, dynamic>> filteredJobs =
      <Map<String, dynamic>>[].obs;
  final RxList<String> selectedFilters = <String>[].obs;
  final RxString searchQuery = ''.obs;
  final RxBool isLoading = true.obs;
  final RxString selectedLocation = 'All Locations'.obs;
  final RxString errorMessage = ''.obs;
  final role = RxnString();
  bool get isCandidate => role.value?.trim().toLowerCase() == 'candidate';
  bool get canApply =>
      !['recruiter', 'company'].contains(role.value?.trim().toLowerCase());

  /// True while the server is asked for a search that no loaded job matches.
  final isSearching = false.obs;

  /// Corrected spelling used for the jobs shown; empty when not corrected.
  final correctedQuery = ''.obs;

  Worker? _jobsWorker;
  int _jobsRequest = 0;
  Timer? _serverSearchDelay;
  int _serverSearchRequest = 0;

  /// The search whose server results are on screen.
  String _serverQuery = '';

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _jobsWorker = ever(
      JobCatalogUpdates.revision,
      (_) => fetchJobs(showLoading: false),
    );
    _loadRole();
    fetchJobs();
  }

  Future<void> _loadRole() async {
    role.value = (await Get.find<AuthStorageService>().getUserRole())
        ?.trim()
        .toLowerCase();
  }

  Future<void> fetchJobs({bool showLoading = true}) async {
    final request = ++_jobsRequest;
    isLoading.value = showLoading && jobs.isEmpty;
    errorMessage.value = '';

    final result = await _getJobsUseCase(limit: 100);

    if (isClosed || request != _jobsRequest) return;
    result.fold(
      (failure) {
        errorMessage.value = jobs.isEmpty ? failure.message : '';
        isLoading.value = false;
        Get.snackbar(
          'Error',
          failure.message,
          snackPosition: SnackPosition.BOTTOM,
        );
      },
      (success) {
        jobs.assignAll(success.data.jobs.map(_toJobMap));
        applyFilters();
        isLoading.value = false;
      },
    );
  }

  // The UI works with maps rather than JobModel.
  Map<String, dynamic> _toJobMap(JobModel job) =>
      job.toDisplayMap()..['raw'] = job.toJson();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) fetchJobs(showLoading: false);
  }

  @override
  void onClose() {
    _jobsRequest++;
    _serverSearchRequest++;
    _serverSearchDelay?.cancel();
    _jobsWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.onClose();
  }

  void toggleFilter(String filter) {
    if (selectedFilters.contains(filter)) {
      selectedFilters.remove(filter);
    } else {
      selectedFilters.add(filter);
    }
    applyFilters();
  }

  void updateSearchQuery(String query) {
    searchQuery.value = query;
    applyFilters();
  }

  void updateLocation(String location) {
    selectedLocation.value = location;
    applyFilters();
  }

  void applyFilters() {
    var filtered = jobs.where((job) {
      // Search filter
      final trimmed = searchQuery.value.trim();
      if (trimmed.isNotEmpty) {
        final query = trimmed.toLowerCase();
        // allow multi-keyword search: any token matching any of the fields
        final tokens = query.split(RegExp(r"\s+"));

        final title = (job['title'] ?? '').toString().toLowerCase();
        final company = (job['company'] ?? '').toString().toLowerCase();
        final location = (job['location'] ?? '').toString().toLowerCase();

        final matched = tokens.any(
          (t) =>
              title.contains(t) || company.contains(t) || location.contains(t),
        );

        if (!matched) return false;
      }

      // Location filter
      if (!_isInSelectedLocation(job)) return false;

      // Job Type filter
      if (selectedFilters.contains('Job Type')) {
        // Additional job type filtering logic can be added here
      }

      // Date posted filter
      if (selectedFilters.contains('Date posted')) {
        // Additional date filtering logic can be added here
      }

      return true;
    }).toList();

    _serverSearchDelay?.cancel();
    _serverSearchRequest++;
    final query = searchQuery.value.trim();
    if (filtered.isNotEmpty || jobs.isEmpty || query.length < 3) {
      _serverQuery = '';
      correctedQuery.value = '';
      isSearching.value = false;
      filteredJobs.assignAll(filtered);
      return;
    }

    // No loaded job matches. The server also reads descriptions and corrects
    // typos, so ask it once the person stops typing.
    if (query != _serverQuery) {
      filteredJobs.clear();
      correctedQuery.value = '';
    }
    isSearching.value = filteredJobs.isEmpty;
    _serverSearchDelay = Timer(
      const Duration(milliseconds: 400),
      () => _searchServer(query),
    );
  }

  bool _isInSelectedLocation(Map<String, dynamic> job) =>
      selectedLocation.value == 'All Locations' ||
      job['location'].toString().toLowerCase() ==
          selectedLocation.value.toLowerCase();

  Future<void> _searchServer(String query) async {
    final request = ++_serverSearchRequest;
    final result = await _getJobsUseCase(limit: 100, search: query);
    if (isClosed || request != _serverSearchRequest) return;
    result.fold((_) {}, (success) {
      _serverQuery = query;
      correctedQuery.value = success.data.correctedQuery;
      filteredJobs.assignAll(
        success.data.jobs.map(_toJobMap).where(_isInSelectedLocation),
      );
    });
    isSearching.value = false;
  }

  void onJobTap(Map<String, dynamic> job) {
    // Navigate to job details screen
    Get.to(
      () => JobDetailsScreen(jobData: job),
    )?.then((_) => fetchJobs(showLoading: false));
  }

  void onEasyApply(Map<String, dynamic> job) {
    // Handle easy apply
    Get.snackbar(
      'Application Submitted',
      'Your application for ${job['title']} has been submitted!',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
