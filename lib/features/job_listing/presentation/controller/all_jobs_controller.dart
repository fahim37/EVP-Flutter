import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
import '../../../../core/network/services/auth_storage_service.dart';
import '../../data/models/job_model.dart';
import '../../domain/usecases/get_jobs_usecase.dart';

class AllJobsController extends GetxController {
  final GetJobsUseCase _getJobsUseCase;
  final AuthStorageService _authStorageService;

  AllJobsController(this._getJobsUseCase, {AuthStorageService? authStorageService})
    : _authStorageService = authStorageService ?? Get.find<AuthStorageService>();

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
  Worker? _debounceWorker;
  Worker? _sessionWorker;
  int _roleRequest = 0;

  @override
  void onInit() {
    super.onInit();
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
    searchController.dispose();
    super.onClose();
  }

  Future<void> fetchJobs({bool isRefresh = false}) async {
    if (isRefresh) await refreshRole();
    if (isRefresh) {
      currentPage.value = 1;
      jobList.clear();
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

    result.fold(
      (failure) {
        print("DEBUG: AllJobsController fetchJobs failed: ${failure.message}");
        Get.snackbar("Error", failure.message);
      },
      (success) {
        final data = success.data;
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

  void loadMore() {
    if (currentPage.value < totalPages.value &&
        !isMoreLoading.value &&
        !isLoading.value) {
      currentPage.value++;
      fetchJobs();
    }
  }
}
