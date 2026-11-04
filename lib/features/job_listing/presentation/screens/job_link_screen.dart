import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../domain/repo/job_listing_repository.dart';
import 'job_details_screen.dart';

/// Loads shared job links without relying on a previously opened jobs list.
class JobLinkScreen extends StatefulWidget {
  const JobLinkScreen({super.key, required this.jobId});

  final String jobId;

  @override
  State<JobLinkScreen> createState() => _JobLinkScreenState();
}

class _JobLinkScreenState extends State<JobLinkScreen> {
  Map<String, dynamic>? _job;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final result = await Get.find<JobListingRepository>().getJobDetails(
        widget.jobId,
      );
      if (!mounted) return;
      setState(() {
        result.fold(
          (failure) => _error = failure.statusCode == 404
              ? 'This job is no longer available.'
              : 'Could not load this job. Please try again.',
          (success) => _job = success.data.toDisplayMap(),
        );
      });
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Could not load this job. Please try again.');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_job != null) return JobDetailsScreen(jobData: _job!);
    return Scaffold(
      appBar: AppBar(title: const Text('Job Details')),
      body: Center(
        child: _error == null
            ? const CircularProgressIndicator()
            : Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(_error!, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: _load, child: const Text('Retry')),
                  ],
                ),
              ),
      ),
    );
  }
}
