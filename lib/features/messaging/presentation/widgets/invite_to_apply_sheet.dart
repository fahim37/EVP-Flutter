import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/job_invite_model.dart';
import '../../data/repositories/messaging_repository.dart';

const _brand = Color(0xFF2B7FD0);
const _noteMax = 1000;

/// Lets a recruiter or company pick one of their open jobs and invite the
/// candidate to apply. Returns the chat id the invite was posted in, or null
/// when nothing was sent.
Future<String?> showInviteToApplySheet(
  BuildContext context, {
  required String candidateId,
  String? candidateName,
}) {
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => _InviteToApplySheet(
      candidateId: candidateId,
      candidateName: candidateName,
    ),
  );
}

class _InviteToApplySheet extends StatefulWidget {
  const _InviteToApplySheet({required this.candidateId, this.candidateName});

  final String candidateId;
  final String? candidateName;

  @override
  State<_InviteToApplySheet> createState() => _InviteToApplySheetState();
}

class _InviteToApplySheetState extends State<_InviteToApplySheet> {
  final _repository = Get.find<MessagingRepository>();
  final _note = TextEditingController();
  InvitableJobsResult? _result;
  String? _loadError;
  String? _selectedJobId;
  bool _sending = false;

  String get _firstName {
    final name = widget.candidateName?.trim() ?? '';
    return name.isEmpty ? 'this candidate' : name.split(RegExp(r'\s+')).first;
  }

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loadError = null;
      _result = null;
    });
    try {
      final result = await _repository.fetchInvitableJobs(widget.candidateId);
      if (mounted) setState(() => _result = result);
    } catch (e) {
      if (mounted) {
        setState(
          () => _loadError = MessagingRepository.errorMessage(
            e,
            "We couldn't load your jobs.",
          ),
        );
      }
    }
  }

  Future<void> _send() async {
    final jobId = _selectedJobId;
    if (jobId == null || _sending) return;
    setState(() => _sending = true);
    try {
      final roomId = await _repository.sendJobInvite(
        candidateId: widget.candidateId,
        jobId: jobId,
        note: _note.text,
      );
      if (!mounted) return;
      Navigator.of(context).pop(roomId);
      Get.snackbar(
        'Invitation sent',
        'We sent the job to $_firstName.',
        snackPosition: SnackPosition.BOTTOM,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      Get.snackbar(
        'Not sent',
        MessagingRepository.errorMessage(e, 'Please try again.'),
        snackPosition: SnackPosition.BOTTOM,
      );
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final outOfInvites = result != null && result.remainingToday <= 0;
    final canSend = _selectedJobId != null &&
        !_sending &&
        result != null &&
        result.candidateAcceptsInvites &&
        !outOfInvites;

    return Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Invite $_firstName to apply',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            "Pick one of your open jobs. We'll send it as a message with a link to apply.",
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          ),
          const SizedBox(height: 16),
          Flexible(child: _buildBody(result, outOfInvites)),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: _brand,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: canSend ? _send : null,
              icon: _sending
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, size: 18),
              label: const Text('Send invitation'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(InvitableJobsResult? result, bool outOfInvites) {
    if (_loadError != null) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(_loadError!, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          OutlinedButton(onPressed: _load, child: const Text('Try again')),
        ],
      );
    }
    if (result == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 32),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (!result.candidateAcceptsInvites) {
      return _InfoBox(
        '$_firstName has turned off job invitations. You can still send them a message.',
      );
    }
    if (result.jobs.isEmpty) {
      return const _InfoBox(
        "You don't have any open jobs to invite them to. Post a job first.",
      );
    }

    final allUsed = result.jobs.every((job) => !job.available);
    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final job in result.jobs) _jobTile(job),
          if (allUsed)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '$_firstName has already been invited to, or applied for, all of your open jobs.',
                style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
              ),
            ),
          const SizedBox(height: 12),
          TextField(
            controller: _note,
            maxLength: _noteMax,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Personal note (optional)',
              hintText:
                  "Hi $_firstName, I liked your profile and think you'd be a great fit.",
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
          Text(
            outOfInvites
                ? "You've reached today's limit of ${result.dailyLimit} invitations. Try again tomorrow."
                : '${result.remainingToday} of ${result.dailyLimit} invitations left today.',
            style: TextStyle(
              fontSize: 12,
              color: outOfInvites ? Colors.red.shade700 : Colors.grey.shade600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _jobTile(InvitableJobModel job) {
    final selected = _selectedJobId == job.id;
    final subtitle = [
      job.companyName,
      job.location,
    ].where((e) => (e ?? '').trim().isNotEmpty).join(' · ');

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? const Color(0xFFEAF3FC) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected ? _brand : Colors.grey.shade300,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: job.available
              ? () => setState(() => _selectedJobId = job.id)
              : null,
          child: Opacity(
            opacity: job.available ? 1 : 0.55,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    color: selected ? _brand : Colors.grey.shade500,
                    size: 20,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          job.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        if (subtitle.isNotEmpty)
                          Text(
                            subtitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ),
                  if (!job.available)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        job.applied ? 'Applied' : 'Invited',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(text, style: TextStyle(color: Colors.grey.shade700)),
    );
  }
}
