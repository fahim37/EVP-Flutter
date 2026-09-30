import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/models/job_fit_insight.dart';
import '../../data/repo/job_fit_repository.dart';

class JobFitPanel extends StatefulWidget {
  const JobFitPanel({super.key, required this.jobId});

  final String jobId;

  @override
  State<JobFitPanel> createState() => _JobFitPanelState();
}

class _JobFitPanelState extends State<JobFitPanel> {
  late final JobFitRepository _repository;
  JobFitInsight? _insight;
  String? _error;
  bool _isLoading = false;
  bool _isExpanded = false;

  @override
  void initState() {
    super.initState();
    _repository = Get.find<JobFitRepository>();
  }

  @override
  void didUpdateWidget(covariant JobFitPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.jobId == widget.jobId) return;
    _insight = null;
    _error = null;
    _isLoading = false;
    _isExpanded = false;
  }

  Future<void> _analyze() async {
    if (_isLoading) return;
    if (_insight != null) {
      setState(() => _isExpanded = !_isExpanded);
      return;
    }

    setState(() {
      _isExpanded = true;
      _isLoading = true;
      _error = null;
    });

    final result = await _repository.getInsight(widget.jobId);
    if (!mounted) return;

    result.fold(
      (failure) {
        setState(() {
          _error = failure.statusCode == 401
              ? 'Sign in as a candidate to check your profile fit.'
              : failure.message.isNotEmpty
              ? failure.message
              : 'Unable to check your profile fit right now.';
          _isLoading = false;
        });
      },
      (success) {
        setState(() {
          _insight = success.data;
          _isLoading = false;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _FitTheme.forCode(_insight?.verdictCode);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: _insight == null ? const Color(0xFFF0F5FA) : theme.background,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: _analyze,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.auto_awesome, size: 20, color: theme.accent),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PROFILE FIT',
                          style: TextStyle(
                            fontSize: 10,
                            color: Colors.grey.shade600,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _insight != null
                              ? _insight!.verdictMessage
                              : _isLoading
                              ? 'Checking...'
                              : _error != null
                              ? 'Fit unavailable'
                              : 'Check your fit',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: _insight == null
                                ? Colors.black87
                                : theme.foreground,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_isLoading)
                    const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  else if (_insight != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.72),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '${_insight!.score.round()}%',
                        style: TextStyle(
                          color: theme.foreground,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade400),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text(
                        'Analyze',
                        style: TextStyle(color: Colors.black87, fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: !_isExpanded
              ? const SizedBox.shrink()
              : Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: _buildDetails(theme),
                ),
        ),
      ],
    );
  }

  Widget _buildDetails(_FitTheme theme) {
    if (_isLoading) {
      return const Text(
        'Checking fit...',
        style: TextStyle(fontSize: 13, color: Colors.black54),
      );
    }
    if (_error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _error!,
            style: const TextStyle(fontSize: 13, color: Color(0xFFBE123C)),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _analyze,
            icon: const Icon(Icons.refresh, size: 17),
            label: const Text('Try again'),
          ),
        ],
      );
    }

    final insight = _insight;
    if (insight == null) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 10),
            decoration: BoxDecoration(
              color: theme.background,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              children: [
                const Text(
                  'SCORE',
                  style: TextStyle(fontSize: 10, color: Colors.black54),
                ),
                Text(
                  '${insight.score.round()}%',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: theme.foreground,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (insight.aiSummary.isNotEmpty) ...[
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              border: Border.all(color: const Color(0xFFDBEAFE)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'AI Insight',
                  style: TextStyle(
                    color: AppColors.primaryBlue,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  insight.aiSummary,
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        _SkillSection(
          title: 'Matched skills',
          skills: insight.matchedSkills,
          emptyText: 'No overlapping skills detected yet.',
        ),
        const SizedBox(height: 12),
        _SkillSection(
          title: 'Missing skills',
          skills: insight.missingSkills,
          emptyText:
              'Great news! You already cover all highlighted requirements.',
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() => _isExpanded = false),
            child: const Text('Hide details'),
          ),
        ),
      ],
    );
  }
}

class _SkillSection extends StatelessWidget {
  const _SkillSection({
    required this.title,
    required this.skills,
    required this.emptyText,
  });

  final String title;
  final List<String> skills;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 7),
        if (skills.isEmpty)
          Text(
            emptyText,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          )
        else
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: skills
                .take(14)
                .map(
                  (skill) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(skill, style: const TextStyle(fontSize: 11)),
                  ),
                )
                .toList(growable: false),
          ),
      ],
    );
  }
}

class _FitTheme {
  const _FitTheme({
    required this.background,
    required this.foreground,
    required this.accent,
  });

  final Color background;
  final Color foreground;
  final Color accent;

  factory _FitTheme.forCode(String? code) {
    switch (code) {
      case 'STRONG_MATCH':
        return const _FitTheme(
          background: Color(0xFFECFDF5),
          foreground: Color(0xFF065F46),
          accent: Color(0xFF10B981),
        );
      case 'MISSING_SOME':
        return const _FitTheme(
          background: Color(0xFFFFFBEB),
          foreground: Color(0xFF92400E),
          accent: Color(0xFFF59E0B),
        );
      case 'MISSING_MOST':
        return const _FitTheme(
          background: Color(0xFFFFF1F2),
          foreground: Color(0xFF9F1239),
          accent: Color(0xFFF43F5E),
        );
      case 'PARTIAL_MATCH':
      default:
        return const _FitTheme(
          background: Color(0xFFECFEFF),
          foreground: Color(0xFF155E75),
          accent: Color(0xFF06B6D4),
        );
    }
  }
}
