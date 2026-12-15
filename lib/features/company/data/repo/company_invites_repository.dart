import '../../../../core/network/api_client.dart';
import '../../../../core/network/constants/api_constants.dart';
import '../../../../core/network/network_result.dart';
import '../model/company_invite_model.dart';

class CompanyInvitesRepository {
  CompanyInvitesRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Invitations waiting for the signed-in recruiter's answer.
  NetworkResult<List<CompanyInviteModel>> fetchReceived() => _apiClient.get(
    ApiConstants.company.recruiterInvites,
    fromJsonT: (json) => _list(json, CompanyInviteModel.received),
  );

  /// Unanswered invitations the signed-in company has sent.
  NetworkResult<List<CompanyInviteModel>> fetchSent() => _apiClient.get(
    ApiConstants.company.sentInvites,
    fromJsonT: (json) => _list(json, CompanyInviteModel.sent),
  );

  /// Recruiters accept or decline; companies reject to cancel an invitation.
  NetworkResult<bool> answer(String inviteId, {required bool accept}) =>
      _apiClient.patch(
        ApiConstants.company.updateRecCompany(inviteId),
        data: {'status': accept ? 'accepted' : 'rejected'},
        fromJsonT: (_) => true,
      );

  static List<CompanyInviteModel> _list(
    dynamic json,
    CompanyInviteModel Function(Map<String, dynamic>) parse,
  ) => json is List
      ? json
            .whereType<Map>()
            .map((item) => parse(item.cast<String, dynamic>()))
            .toList()
      : [];
}
