import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/common/widgets/profile_placeholders.dart';

import '../../data/model/company_invite_model.dart';
import '../../data/repo/company_invites_repository.dart';

/// Pending company invitations. Shows nothing while there are none.
///
/// Recruiters accept or decline; companies ([isCompany]) can cancel.
class CompanyInvitesSection extends StatefulWidget {
  const CompanyInvitesSection({
    super.key,
    required this.isCompany,
    this.currentCompanyName,
    this.onAnswered,
    this.repository,
  });

  final bool isCompany;

  /// The company the recruiter is connected to now. It must be left first.
  final String? currentCompanyName;

  /// Runs after an invitation is accepted.
  final Future<void> Function()? onAnswered;

  final CompanyInvitesRepository? repository;

  @override
  State<CompanyInvitesSection> createState() => _CompanyInvitesSectionState();
}

class _CompanyInvitesSectionState extends State<CompanyInvitesSection> {
  late final CompanyInvitesRepository _repository =
      widget.repository ?? CompanyInvitesRepository(Get.find());

  List<CompanyInviteModel> _invites = const [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final result = widget.isCompany
        ? await _repository.fetchSent()
        : await _repository.fetchReceived();
    if (!mounted) return;
    // Stay hidden if this fails: the rest of the page still works.
    result.fold((_) {}, (success) => setState(() => _invites = success.data));
  }

  Future<void> _answer(CompanyInviteModel invite, {required bool accept}) async {
    setState(() => _busy = true);
    final messenger = ScaffoldMessenger.of(context);
    final result = await _repository.answer(invite.id, accept: accept);

    final message = result.fold(
      (fail) => fail.message,
      (_) => accept
          ? 'You are now connected to ${invite.name}'
          : widget.isCompany
          ? 'Invitation cancelled'
          : 'Invitation declined',
    );
    messenger.showSnackBar(SnackBar(content: Text(message)));

    // Reload after a failure too: the other side may have answered already.
    if (mounted) await _load();
    if (mounted) setState(() => _busy = false);
    if (accept && result.isRight()) await widget.onAnswered?.call();
  }

  @override
  Widget build(BuildContext context) {
    if (_invites.isEmpty) return const SizedBox.shrink();

    final current = widget.currentCompanyName?.trim() ?? '';
    final String hint;
    if (widget.isCompany) {
      hint = 'These recruiters will be connected once they accept.';
    } else if (current.isNotEmpty) {
      hint =
          'You are connected to $current. Leave it first to accept another invitation.';
    } else {
      hint = 'Once you accept, jobs you post will appear under that company.';
    }

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFBBD7F2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isCompany ? 'Invitations Sent' : 'Company Invitations',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            hint,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          for (final invite in _invites) ...[
            const Divider(height: 24),
            _inviteRow(invite, canAccept: current.isEmpty),
          ],
        ],
      ),
    );
  }

  Widget _inviteRow(CompanyInviteModel invite, {required bool canAccept}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                width: 44,
                height: 44,
                child: ProfileAvatarImage(
                  url: invite.imageUrl,
                  name: [invite.name],
                  isCompany: !widget.isCompany,
                  fontSize: 16,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    invite.name,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (invite.detail.isNotEmpty)
                    Text(
                      invite.detail,
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.black54,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 10,
          runSpacing: 8,
          children: [
            if (!widget.isCompany)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2B7FD0),
                  foregroundColor: Colors.white,
                ),
                onPressed: _busy || !canAccept
                    ? null
                    : () => _answer(invite, accept: true),
                child: const Text('Accept'),
              ),
            OutlinedButton(
              onPressed: _busy ? null : () => _answer(invite, accept: false),
              child: Text(widget.isCompany ? 'Cancel invitation' : 'Decline'),
            ),
          ],
        ),
      ],
    );
  }
}
