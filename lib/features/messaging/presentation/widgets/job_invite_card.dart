import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../job_listing/presentation/screens/job_link_screen.dart';
import '../../data/models/job_invite_model.dart';

const _brand = Color(0xFF2B7FD0);

/// A job invitation inside a chat. Candidates can open the job to apply or say
/// they're not interested; the sender sees the invitation's status.
class JobInviteCard extends StatelessWidget {
  const JobInviteCard({
    super.key,
    required this.invite,
    required this.isCandidate,
    this.onDecline,
    this.declining = false,
  });

  final JobInviteModel invite;
  final bool isCandidate;
  final VoidCallback? onDecline;
  final bool declining;

  ({String label, Color fg, Color bg, IconData icon}) get _status {
    switch (invite.status) {
      case 'applied':
        return (
          label: 'Applied',
          fg: const Color(0xFF15803D),
          bg: const Color(0xFFDCFCE7),
          icon: Icons.check_circle,
        );
      case 'declined':
        return (
          label: 'Not interested',
          fg: Colors.grey.shade700,
          bg: Colors.grey.shade200,
          icon: Icons.cancel,
        );
      case 'viewed':
        return (
          label: isCandidate ? 'New' : 'Seen',
          fg: const Color(0xFFB45309),
          bg: const Color(0xFFFEF3C7),
          icon: Icons.visibility,
        );
      default:
        return (
          label: isCandidate ? 'New' : 'Sent',
          fg: const Color(0xFF1D4ED8),
          bg: const Color(0xFFDBEAFE),
          icon: Icons.schedule,
        );
    }
  }

  String _pretty(String? value) {
    if (value == null || value.isEmpty) return '';
    return value
        .replaceAll(RegExp(r'[_-]+'), ' ')
        .split(' ')
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  void _openJob() {
    if (invite.jobId.isEmpty) return;
    Get.to(() => JobLinkScreen(jobId: invite.jobId));
  }

  @override
  Widget build(BuildContext context) {
    final job = invite.job;
    final status = _status;
    final canApply = job?.canApply ?? true;
    final workType = [
      _pretty(job?.locationType),
      _pretty(job?.employmentType),
    ].where((e) => e.isNotEmpty).join(' · ');

    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [_brand, Color(0xFF4F9BE6)],
              ),
            ),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'JOB INVITATION',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: status.bg,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(status.icon, size: 12, color: status.fg),
                      const SizedBox(width: 4),
                      Text(
                        status.label,
                        style: TextStyle(
                          color: status.fg,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  job?.title ?? 'Job',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: Colors.black87,
                  ),
                ),
                if (job?.companyName != null)
                  Text(
                    job!.companyName!,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                const SizedBox(height: 8),
                if (job?.location != null)
                  _Fact(icon: Icons.location_on_outlined, text: job!.location!),
                if (workType.isNotEmpty)
                  _Fact(icon: Icons.work_outline, text: workType),
                if (job?.salary != null)
                  _Fact(icon: Icons.payments_outlined, text: job!.salary!),
                if (invite.note != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      invite.note!,
                      style: const TextStyle(height: 1.35),
                    ),
                  ),
                ],
                if (!canApply && !invite.isApplied) ...[
                  const SizedBox(height: 8),
                  Text(
                    job?.closedReason ??
                        'This job is no longer accepting applications.',
                    style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                  ),
                ],
                const SizedBox(height: 12),
                if (isCandidate && invite.isOpen && canApply)
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: _brand,
                          ),
                          onPressed: _openJob,
                          child: const Text('View & apply'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: declining ? null : onDecline,
                          child: Text(
                            declining ? 'Saving…' : 'Not interested',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: invite.jobId.isEmpty ? null : _openJob,
                      child: const Text('View job'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey.shade500),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }
}
