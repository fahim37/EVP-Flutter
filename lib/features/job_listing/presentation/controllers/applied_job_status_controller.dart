import 'package:get/get.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/services/auth_storage_service.dart';

/// Shared candidate application state used by job cards and job details.
///
/// The backend returns only job IDs, so all visible cards share one small
/// request instead of loading the candidate's full application history.
class AppliedJobStatusController extends GetxController {
  final ApiClient _apiClient;
  final AuthStorageService _authStorageService;

  AppliedJobStatusController({
    required ApiClient apiClient,
    required AuthStorageService authStorageService,
  }) : _apiClient = apiClient,
       _authStorageService = authStorageService;

  final appliedJobIds = <String>[].obs;
  final isLoading = false.obs;

  String? _loadedUserId;

  bool isApplied(String? jobId) {
    final normalizedId = jobId?.trim() ?? '';
    return normalizedId.isNotEmpty && appliedJobIds.contains(normalizedId);
  }

  @override
  void onInit() {
    super.onInit();
    refresh();
  }

  Future<void> refresh() async {
    if (isLoading.value) return;
    isLoading.value = true;

    try {
      final role = (await _authStorageService.getUserRole())
          ?.trim()
          .toLowerCase();
      final userId = await _authStorageService.getUserId();

      if (role != 'candidate' || userId == null || userId.isEmpty) {
        clear();
        return;
      }

      if (_loadedUserId != userId) {
        appliedJobIds.clear();
        _loadedUserId = userId;
      }

      final result = await _apiClient.get<List<String>>(
        ApiConstants.jobs.myAppliedJobIds,
        fromJsonT: (json) {
          if (json is! Map) return <String>[];
          final ids = json['jobIds'];
          if (ids is! List) return <String>[];
          return ids
              .map((id) => id.toString())
              .where((id) => id.isNotEmpty)
              .toList(growable: false);
        },
      );

      result.fold((_) {}, (success) => appliedJobIds.assignAll(success.data));
    } finally {
      isLoading.value = false;
    }
  }

  void markApplied(String jobId) {
    final normalizedId = jobId.trim();
    if (normalizedId.isNotEmpty && !appliedJobIds.contains(normalizedId)) {
      appliedJobIds.add(normalizedId);
    }
  }

  void clear() {
    _loadedUserId = null;
    appliedJobIds.clear();
  }
}
