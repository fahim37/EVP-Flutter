class JobAvailability {
  final String status;
  final bool canApply;
  final String? message;

  const JobAvailability(this.status, this.canApply, this.message);

  String get label => status == 'pending'
      ? 'Pending approval'
      : '${status[0].toUpperCase()}${status.substring(1)}';

  String get closedButtonLabel =>
      status == 'expired' ? 'Expired' : 'Applications closed';

  static Map<String, dynamic> fields(Map<String, dynamic> job) =>
      job['raw'] is Map<String, dynamic>
      ? job['raw'] as Map<String, dynamic>
      : job;

  static DateTime? deadline(Map<String, dynamic> job) {
    final raw = fields(job);
    return DateTime.tryParse(
      (raw['deadline'] ?? raw['expiryDate'] ?? '').toString(),
    );
  }

  factory JobAvailability.fromJob(Map<String, dynamic>? job, {DateTime? now}) {
    if (job == null) {
      return const JobAvailability(
        'loading',
        false,
        'Checking job availability...',
      );
    }
    final raw = fields(job);
    final currentTime = now ?? DateTime.now();
    final expiry = deadline(job);
    final published = DateTime.tryParse((raw['publishDate'] ?? '').toString());
    var status = (raw['displayStatus'] as String?) ?? 'published';
    if (raw['arcrivedJob'] == true) {
      status = 'archived';
    } else if (expiry != null && !expiry.isAfter(currentTime)) {
      status = 'expired';
    } else if (raw['jobApprove'] == 'denied') {
      status = 'denied';
    } else if (raw['adminApprove'] == false ||
        (raw['jobApprove'] != null &&
            raw['jobApprove'] != '' &&
            raw['jobApprove'] != 'approved')) {
      status = 'pending';
    } else if (published != null && published.isAfter(currentTime)) {
      status = 'scheduled';
    }
    final deadlineValue = raw['deadline'] ?? raw['expiryDate'];
    final validDeadline =
        deadlineValue == null || deadlineValue == '' || expiry != null;
    final canApply =
        status == 'published' &&
        raw['status'] != 'deactivate' &&
        raw['canApply'] != false &&
        validDeadline;
    if (status == 'published' && !canApply) status = 'closed';
    final message = canApply
        ? null
        : status == 'expired'
        ? 'This job has expired and is no longer accepting applications.'
        : raw['applicationClosedReason'] as String? ??
              (status == 'scheduled'
                  ? 'Applications for this job are not open yet.'
                  : 'This job is not currently accepting applications.');
    return JobAvailability(status, canApply, message);
  }
}
