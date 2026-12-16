import 'package:dio/dio.dart';

import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/network_result.dart';
import '../../../job_listing/data/models/job_listing_response_model.dart';
import '../../domain/repo/search_repository.dart';
import '../models/people_search_result.dart';

class SearchRepositoryImpl implements SearchRepository {
  final ApiClient apiClient;

  SearchRepositoryImpl({required this.apiClient});

  @override
  NetworkResult<PeopleSearchResult> searchPeople(
    String q, {
    CancelToken? cancelToken,
  }) {
    return apiClient.get(
      ApiConstants.search.people(q),
      options: Options(headers: {'X-Skip-Auth': true}),
      cancelToken: cancelToken,
      fromJsonT: PeopleSearchResult.fromJson,
    );
  }

  @override
  NetworkResult<JobListingResponseModel> searchJobs({
    required String title,
    int page = 1,
    int limit = 10,
  }) {
    return apiClient.get(
      ApiConstants.search.jobs(title, page, limit),
      fromJsonT: (json) => JobListingResponseModel.fromJson(json),
    );
  }
}
