import '../../../company/data/model/seach_all_user_response_model.dart';

/// People found by a search, and the corrected spelling when nothing matched
/// the text as typed.
class PeopleSearchResult {
  const PeopleSearchResult({this.users = const [], this.correctedQuery = ''});

  final List<SeachAllUserResponseModel> users;

  /// Empty when the search was not corrected.
  final String correctedQuery;

  /// A server without spelling correction answers with only the list of users.
  factory PeopleSearchResult.fromJson(dynamic json) {
    final users = json is Map ? json['users'] : json;
    return PeopleSearchResult(
      users: (users is List ? users : const [])
          .whereType<Map<String, dynamic>>()
          .map(SeachAllUserResponseModel.fromJson)
          .toList(),
      correctedQuery: json is Map
          ? (json['correctedQuery'] as String? ?? '')
          : '',
    );
  }
}
