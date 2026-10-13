import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/network/constants/api_constants.dart';

void main() {
  test('job search uses the backend q parameter and encodes the query', () {
    final uri = Uri.parse(
      ApiConstants.jobs.getJobs(1, 10, search: 'charity coordinator'),
    );

    expect(uri.path, '/api/v1/jobs');
    expect(uri.queryParameters['page'], '1');
    expect(uri.queryParameters['limit'], '10');
    expect(uri.queryParameters['q'], 'charity coordinator');
    expect(uri.queryParameters.containsKey('search'), isFalse);
  });

  test('job browse omits q when there is no search term', () {
    final uri = Uri.parse(ApiConstants.jobs.getJobs(2, 10));

    expect(uri.queryParameters['page'], '2');
    expect(uri.queryParameters['limit'], '10');
    expect(uri.queryParameters.containsKey('q'), isFalse);
  });
}
