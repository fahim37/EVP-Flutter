import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/job_card_display.dart';
import '../../data/models/chatbot_card.dart';

const _ink = Color(0xFF1E293B);
const _muted = Color(0xFF64748B);
const _line = Color(0xFFE2E8F0);

/// The cards under one assistant answer.
class ChatbotCards extends StatelessWidget {
  const ChatbotCards({
    super.key,
    required this.cards,
    required this.currency,
    required this.onOpenPage,
    required this.onOpenJob,
  });

  final List<ChatbotCard> cards;
  final String currency;

  /// Called with a website path such as `/user-pricing`.
  final ValueChanged<String> onOpenPage;
  final ValueChanged<String> onOpenJob;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final card in cards)
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: _line),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F0F172A),
                  blurRadius: 12,
                  offset: Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.white,
              clipBehavior: Clip.antiAlias,
              borderRadius: BorderRadius.circular(15),
              child: switch (card) {
                ChatbotPlansCard() => _plans(card),
                ChatbotJobsCard() => _jobs(card),
                ChatbotPageCard() => _page(card),
              },
            ),
          ),
      ],
    );
  }

  Widget _plans(ChatbotPlansCard card) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const _Heading('Candidate plans'),
      for (final (index, plan) in card.plans.indexed) ...[
        if (index > 0) const Divider(height: 1, color: _line),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: Text(plan.title, style: _titleStyle)),
                  const SizedBox(width: 10),
                  Text.rich(
                    TextSpan(
                      text: plan.priceLabel(currency),
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _ink,
                      ),
                      children: [
                        if (plan.period.isNotEmpty)
                          TextSpan(
                            text: ' ${plan.period}',
                            style: const TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w500,
                              color: _muted,
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
              for (final feature in plan.features.take(3))
                Padding(
                  padding: const EdgeInsets.only(top: 5),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 1),
                        child: Icon(
                          Icons.check_rounded,
                          size: 15,
                          color: AppColors.primaryBlue,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Expanded(child: Text(feature, style: _smallStyle)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
      _Action('See plans', () => onOpenPage('/user-pricing')),
    ],
  );

  Widget _jobs(ChatbotJobsCard card) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      _Heading(
        card.matched
            ? '${card.total} ${card.total == 1 ? 'job' : 'jobs'} found'
            : 'Latest jobs',
      ),
      for (final (index, job) in card.jobs.indexed) ...[
        if (index > 0) const Divider(height: 1, color: _line),
        _JobRow(job: job, onTap: () => onOpenJob(job.id)),
      ],
      if (card.total > card.jobs.length)
        _Action('Browse all jobs', () => onOpenPage('/alljobs')),
    ],
  );

  Widget _page(ChatbotPageCard card) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(card.title, style: _titleStyle),
            if (card.text.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(card.text, style: _smallStyle),
            ],
          ],
        ),
      ),
      _Action(card.button, () => onOpenPage(card.href)),
    ],
  );
}

const _titleStyle = TextStyle(
  fontSize: 14,
  height: 1.3,
  fontWeight: FontWeight.w600,
  color: _ink,
);
const _smallStyle = TextStyle(fontSize: 12.5, height: 1.35, color: _muted);

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: const BoxDecoration(
      color: Color(0xFFF8FAFC),
      border: Border(bottom: BorderSide(color: _line)),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: _muted,
      ),
    ),
  );
}

class _Action extends StatelessWidget {
  const _Action(this.label, this.onPressed);

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
    child: FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primaryBlue,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(44),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
      child: Text(label, textAlign: TextAlign.center),
    ),
  );
}

class _JobRow extends StatelessWidget {
  const _JobRow({required this.job, required this.onTap});

  final ChatbotJob job;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tags = [
      if (job.employmentType != null) employmentTypeLabel(job.employmentType),
      if (job.locationType != null) locationTypeLabel(job.locationType),
      if (job.salary != null) job.salary!,
    ];
    const placeholder = ColoredBox(
      color: Color(0xFFEFF6FF),
      child: Icon(
        Icons.work_outline_rounded,
        size: 20,
        color: AppColors.primaryBlue,
      ),
    );
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: SizedBox.square(
                dimension: 42,
                child: job.logo == null
                    ? placeholder
                    : CachedNetworkImage(
                        imageUrl: job.logo!,
                        fit: BoxFit.cover,
                        placeholder: (_, _) => placeholder,
                        errorWidget: (_, _, _) => placeholder,
                      ),
              ),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    job.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: _titleStyle,
                  ),
                  for (final line in [?job.company, ?job.location])
                    Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: _smallStyle,
                    ),
                  if (tags.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Wrap(
                        spacing: 5,
                        runSpacing: 5,
                        children: [
                          for (final tag in tags)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                tag,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFF475569),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded, color: _muted),
          ],
        ),
      ),
    );
  }
}
