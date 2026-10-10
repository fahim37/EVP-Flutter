import 'dart:async';
import 'package:flutter/material.dart';
import '../../domain/job_availability.dart';

/// Rechecks the deadline while a screen stays open and when the app resumes.
class JobAvailabilityBuilder extends StatefulWidget {
  final Map<String, dynamic>? job;
  final Widget Function(BuildContext, JobAvailability) builder;
  const JobAvailabilityBuilder({
    super.key,
    required this.job,
    required this.builder,
  });

  @override
  State<JobAvailabilityBuilder> createState() => _JobAvailabilityBuilderState();
}

class _JobAvailabilityBuilderState extends State<JobAvailabilityBuilder>
    with WidgetsBindingObserver {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _schedule();
  }

  @override
  void didUpdateWidget(covariant JobAvailabilityBuilder oldWidget) {
    super.didUpdateWidget(oldWidget);
    _schedule();
  }

  void _schedule() {
    _timer?.cancel();
    final deadline = widget.job == null
        ? null
        : JobAvailability.deadline(widget.job!);
    final delay = deadline?.difference(DateTime.now());
    if (delay != null && delay > Duration.zero) {
      _timer = Timer(delay + const Duration(milliseconds: 1), () {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      setState(() {});
      _schedule();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.builder(context, JobAvailability.fromJob(widget.job));
}
