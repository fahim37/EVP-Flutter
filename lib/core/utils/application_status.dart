bool isUnsuccessfulApplicationStatus(String status) => const {
  'rejected',
  'reject',
  'unsuccessful',
  'not shortlisted',
  'not_shortlisted',
}.contains(status.trim().toLowerCase());

String applicationStatusLabel(
  String status, {
  String pendingLabel = 'Application received',
}) {
  final value = status.trim().toLowerCase();
  if (isUnsuccessfulApplicationStatus(value)) return 'Unsuccessful';
  if (const {
    '',
    'received',
    'application received',
    'pending',
    'applied',
    'review',
    'reviewing',
  }.contains(value)) {
    return pendingLabel;
  }
  if (const {'shortlisted', 'accept', 'accepted'}.contains(value)) {
    return 'Shortlisted';
  }
  return status;
}
