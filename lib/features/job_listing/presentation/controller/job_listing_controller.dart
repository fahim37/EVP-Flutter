import 'package:flutter/widgets.dart';
import '../../../../core/services/job_catalog_updates.dart';
import 'package:get/get.dart';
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

  Worker? _jobsWorker;
  int _jobsRequest = 0;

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
        // Convert JobModel list to Map format for UI compatibility
        final jobMaps = success.data.jobs.map((job) {
          final map = job.toDisplayMap();
          map['raw'] = job.toJson();
          return map;
        }).toList();
        jobs.assignAll(jobMaps);
        applyFilters();
        isLoading.value = false;
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) fetchJobs(showLoading: false);
  }

  @override
  void onClose() {
    _jobsRequest++;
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
      if (selectedLocation.value != 'All Locations' &&
          job['location'].toString().toLowerCase() !=
              selectedLocation.value.toString().toLowerCase()) {
        return false;
      }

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

    filteredJobs.assignAll(filtered);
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
