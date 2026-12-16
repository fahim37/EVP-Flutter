import '../../../../core/services/job_catalog_updates.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../../core/network/services/auth_storage_service.dart';
import '../../data/models/job_model.dart';
import '../../domain/usecases/get_jobs_usecase.dart';

class AllJobsController extends GetxController with WidgetsBindingObserver {
  final GetJobsUseCase _getJobsUseCase;
  final AuthStorageService _authStorageService;

  AllJobsController(
    this._getJobsUseCase, {
    AuthStorageService? authStorageService,
  }) : _authStorageService =
           authStorageService ?? Get.find<AuthStorageService>();

  // State
  var isLoading = false.obs;
  var isMoreLoading = false.obs;
  var jobList = <JobModel>[].obs;

  // Current user role — gates the Apply button (candidates/guests only).
  final role = Rxn<String>();
  bool get canApply {
    final r = role.value?.trim().toLowerCase();
    return r != 'recruiter' && r != 'company';
  }

  bool get isCandidate => role.value?.trim().toLowerCase() == 'candidate';

  // Pagination
  var currentPage = 1.obs;
  var totalPages = 1.obs;
  var totalItems = 0.obs;
  final int itemsPerPage = 10;

  // Search
  final searchController = TextEditingController();
  var searchText = ''.obs;

  /// Corrected spelling used for the jobs shown; empty when not corrected.
  final correctedQuery = ''.obs;
  Worker? _debounceWorker;
  Worker? _sessionWorker;
  int _roleRequest = 0;
  int _jobsRequest = 0;
  bool _refreshingVisible = false;
  Worker? _jobsWorker;

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    _jobsWorker = ever(JobCatalogUpdates.revision, (_) => refreshVisibleJobs());
    _sessionWorker = ever(
      _authStorageService.sessionRevision,
      (_) => refreshRole(),
    );
    _loadRole();
    // Debounce search input
    _debounceWorker = debounce(searchText, (callback) {
      if (callback.length > 2 || callback.isEmpty) {
        fetchJobs(isRefresh: true);
      }
    }, time: const Duration(milliseconds: 500));

    fetchJobs();
  }

  Future<void> _loadRole() async {
    final request = ++_roleRequest;
    final token = await _authStorageService.getAccessToken();
    final storedRole = token == null || token.isEmpty
        ? null
        : await _authStorageService.getUserRole();
    if (!isClosed && request == _roleRequest) {
      role.value = storedRole?.trim().toLowerCase();
    }
  }

  Future<void> refreshRole() => _loadRole();

  @override
  void onClose() {
    _debounceWorker?.dispose();
    _sessionWorker?.dispose();
    _roleRequest++;
    _jobsRequest++;
    _jobsWorker?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    searchController.dispose();
    super.onClose();
  }

  Future<void> fetchJobs({bool isRefresh = false}) async {
    final request = ++_jobsRequest;
    if (isRefresh) await refreshRole();
    if (isRefresh) {
      currentPage.value = 1;
      totalPages.value = 1;
    }

    if (currentPage.value == 1) {
      isLoading.value = true;
    } else {
      isMoreLoading.value = true;
    }

    final query = searchText.value.trim();
    final result = await _getJobsUseCase(
      page: currentPage.value,
      limit: itemsPerPage,
      search: query.isEmpty ? null : query,
    );

    if (isClosed || request != _jobsRequest) return;
    result.fold(
      (failure) {
        print("DEBUG: AllJobsController fetchJobs failed: ${failure.message}");
        Get.snackbar("Error", failure.message);
      },
      (success) {
        final data = success.data;
        correctedQuery.value = data.correctedQuery;
        print(
          "DEBUG: AllJobsController fetchJobs success. Jobs count: ${data.jobs.length}",
        );
        if (data.meta != null) {
          print(
            "DEBUG: Pagination - Current: ${data.meta!.currentPage}, Total: ${data.meta!.totalPages}",
          );
          currentPage.value = data.meta!.currentPage;
          totalPages.value = data.meta!.totalPages;
          totalItems.value = data.meta!.totalItems;
        }

        if (currentPage.value == 1) {
          jobList.assignAll(data.jobs);
        } else {
          jobList.addAll(data.jobs);
        }
      },
    );

    isLoading.value = false;
    isMoreLoading.value = false;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) refreshVisibleJobs();
  }

  Future<void> refreshVisibleJobs() async {
    if (isClosed ||
        _refreshingVisible ||
        isLoading.value ||
        isMoreLoading.value) {
      return;
    }
    if (jobList.isEmpty) return fetchJobs(isRefresh: true);
    _refreshingVisible = true;
    final request = ++_jobsRequest;
    final query = searchText.value.trim();
    final lastPage = currentPage.value;
    final refreshed = <JobModel>[];
    var corrected = '';
    try {
      for (var page = 1; page <= lastPage; page++) {
        final result = await _getJobsUseCase(
          page: page,
          limit: itemsPerPage,
          search: query.isEmpty ? null : query,
        );
        var failed = false;
        result.fold((_) => failed = true, (reply) {
          refreshed.addAll(reply.data.jobs);
          corrected = reply.data.correctedQuery;
        });
        if (failed ||
            isClosed ||
            request != _jobsRequest ||
            query != searchText.value.trim()) {
          return;
        }
      }
      jobList.assignAll(refreshed);
      correctedQuery.value = corrected;
    } finally {
      _refreshingVisible = false;
    }
  }

  void loadMore() {
    if (currentPage.value < totalPages.value &&
        !isMoreLoading.value &&
        !isLoading.value) {
      currentPage.value++;
      fetchJobs();
    }
  }
}
