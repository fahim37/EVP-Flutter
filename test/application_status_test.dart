import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/utils/application_status.dart';

void main() {
  test(
    'legacy and current unsuccessful statuses have the same public label',
    () {
      for (final status in [
        'rejected',
        'REJECTED',
        ' Rejected ',
        'reject',
        'unsuccessful',
        'UNSUCCESSFUL',
        'not shortlisted',
        'not_shortlisted',
      ]) {
        expect(applicationStatusLabel(status), 'Unsuccessful');
        expect(isUnsuccessfulApplicationStatus(status), isTrue);
      }
    },
  );

  test('other application stages keep their labels', () {
    expect(applicationStatusLabel('pending'), 'Application received');
    expect(
      applicationStatusLabel('pending', pendingLabel: 'Reviewing'),
      'Reviewing',
    );
    expect(applicationStatusLabel('shortlisted'), 'Shortlisted');
    expect(isUnsuccessfulApplicationStatus('shortlisted'), isFalse);
    expect(isUnsuccessfulApplicationStatus('pending'), isFalse);
    expect(applicationStatusLabel('Interviewed'), 'Interviewed');
  });
}
