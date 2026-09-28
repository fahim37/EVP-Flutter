import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/network_result.dart';
import '../models/job_fit_insight.dart';

class JobFitRepository {
  final ApiClient _apiClient;

  JobFitRepository({required ApiClient apiClient}) : _apiClient = apiClient;

  NetworkResult<JobFitInsight> getInsight(String jobId) {
    return _apiClient.get<JobFitInsight>(
      ApiConstants.jobs.aiFit(jobId),
      options: Options(receiveTimeout: const Duration(seconds: 60)),
      fromJsonT: JobFitInsight.fromJson,
    );
  }
}
