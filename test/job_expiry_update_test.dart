import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/recruiter_account/data/models/job_update_request_model.dart';

void main() {
  test('expiry extension submits only owner, deadline and extension intent', () {
    final payload = UpdateJobRequest(
      userId: 'owner',
      deadline: '2026-11-08T23:59:59.999Z',
      extendExpiry: true,
    ).toJson();
    expect(payload, {
      'userId': 'owner',
      'deadline': '2026-11-08T23:59:59.999Z',
      'extendExpiry': true,
    });
  });

  test('a partial title edit leaves dates, approval and other job content untouched', () {
    final payload = UpdateJobRequest.fromJson({
      'userId': 'owner', 'title': 'Updated title',
    }).toJson();
    expect(payload, {'userId': 'owner', 'title': 'Updated title'});
  });

  test('legacy explicit dates are serialized without recomputing from duration', () {
    final payload = UpdateJobRequest(
      userId: 'owner', publishDate: '2026-09-01T10:00:00Z',
      deadline: '2026-11-08T10:00:00Z', expiryDate: '2026-11-08T10:00:00Z',
      expirationDateDays: '7',
    ).toJson();
    expect(payload['deadline'], '2026-11-08T10:00:00Z');
    expect(payload['expiryDate'], payload['deadline']);
    expect(payload['publishDate'], '2026-09-01T10:00:00Z');
  });

  test('empty optional enums are omitted and explicit removals of questions remain possible', () {
    final payload = UpdateJobRequest.fromJson({
      'userId': 'owner', 'career_Stage': '', 'employement_Type': '',
      'location_Type': '', 'jobCategoryId': '',
      'applicationRequirement': [], 'customQuestion': [],
    }).toJson();
    expect(payload, {'userId': 'owner', 'applicationRequirement': [], 'customQuestion': []});
  });
}
