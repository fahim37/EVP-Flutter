/// The job shown on an invite card. `canApply` is worked out by the API.
class InviteJobModel {
  InviteJobModel({
    required this.id,
    this.title,
    this.companyName,
    this.location,
    this.locationType,
    this.employmentType,
    this.salary,
    this.canApply = true,
    this.closedReason,
  });

  final String id;
  final String? title;
  final String? companyName;
  final String? location;
  final String? locationType;
  final String? employmentType;
  final String? salary;
  final bool canApply;
  final String? closedReason;

  factory InviteJobModel.fromJson(Map<String, dynamic> json) {
    String? text(dynamic value) {
      final s = value?.toString().trim() ?? '';
      return s.isEmpty ? null : s;
    }

    return InviteJobModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: text(json['title']),
      companyName: text(json['companyName']),
      location: text(json['location']),
      locationType: text(json['location_Type']),
      employmentType: text(json['employement_Type']),
      salary: text(json['salaryRange']) ?? text(json['compensation']),
      canApply: json['canApply'] != false,
      closedReason: text(json['closedReason']),
    );
  }
}

/// A job invitation sent by a recruiter or company inside a chat.
class JobInviteModel {
  JobInviteModel({
    required this.id,
    required this.status,
    required this.jobId,
    this.job,
    this.note,
  });

  final String id;

  /// One of `sent`, `viewed`, `applied` or `declined`.
  final String status;
  final String jobId;
  final InviteJobModel? job;
  final String? note;

  JobInviteModel copyWith({String? status}) => JobInviteModel(
    id: id,
    status: status ?? this.status,
    jobId: jobId,
    job: job,
    note: note,
  );

  bool get isOpen => status == 'sent' || status == 'viewed';
  bool get isApplied => status == 'applied';
  bool get isDeclined => status == 'declined';

  /// Returns null when [value] is not a populated invite (older API or a bare id).
  static JobInviteModel? tryParse(dynamic value) {
    if (value is! Map) return null;
    final json = value.cast<String, dynamic>();
    final jobData = json['jobId'];
    final job = jobData is Map
        ? InviteJobModel.fromJson(jobData.cast<String, dynamic>())
        : null;
    final note = json['note']?.toString().trim() ?? '';
    return JobInviteModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      status: json['status']?.toString() ?? 'sent',
      jobId: job?.id ?? jobData?.toString() ?? '',
      job: job,
      note: note.isEmpty ? null : note,
    );
  }
}

/// One of the recruiter's open jobs, as offered in the "Invite to apply" sheet.
class InvitableJobModel {
  InvitableJobModel({
    required this.id,
    required this.title,
    this.companyName,
    this.location,
    this.invited = false,
    this.applied = false,
  });

  final String id;
  final String title;
  final String? companyName;
  final String? location;
  final bool invited;
  final bool applied;

  bool get available => !invited && !applied;

  factory InvitableJobModel.fromJson(Map<String, dynamic> json) {
    return InvitableJobModel(
      id: (json['_id'] ?? '').toString(),
      title: json['title']?.toString() ?? 'Job',
      companyName: json['companyName']?.toString(),
      location: json['location']?.toString(),
      invited: json['invited'] == true,
      applied: json['applied'] == true,
    );
  }
}

class InvitableJobsResult {
  InvitableJobsResult({
    required this.candidateAcceptsInvites,
    required this.remainingToday,
    required this.dailyLimit,
    required this.jobs,
  });

  final bool candidateAcceptsInvites;
  final int remainingToday;
  final int dailyLimit;
  final List<InvitableJobModel> jobs;

  factory InvitableJobsResult.fromJson(Map<String, dynamic> json) {
    int asInt(dynamic v, int fallback) =>
        v is int ? v : int.tryParse('$v') ?? fallback;
    return InvitableJobsResult(
      candidateAcceptsInvites: json['candidateAcceptsInvites'] != false,
      remainingToday: asInt(json['remainingToday'], 0),
      dailyLimit: asInt(json['dailyLimit'], 25),
      jobs: (json['jobs'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => InvitableJobModel.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}
