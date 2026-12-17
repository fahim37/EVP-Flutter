import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:giveandtake/core/utils/application_status.dart';
import 'package:giveandtake/features/company/presentation/controller/company_details_controller.dart';
import 'package:giveandtake/features/company/presentation/screen/candidate_details_screen.dart';
import '../../data/model/company_applicant_list_response_model.dart';
import '../widget/applicant_email.dart';

class CompanyApplicantsListScreen extends StatefulWidget {
  final String jobId;

  /// Opens on the Top 50 matches instead of all applicants.
  final bool showTopMatches;

  const CompanyApplicantsListScreen({
    super.key,
    required this.jobId,
    this.showTopMatches = false,
  });

  @override
  State<CompanyApplicantsListScreen> createState() =>
      _CompanyApplicantsListScreenState();
}

class _CompanyApplicantsListScreenState
    extends State<CompanyApplicantsListScreen> {
  late final CompanyDetailsController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<CompanyDetailsController>();
    _open(widget.showTopMatches);
  }

  void _open(bool topMatches) {
    controller.openApplicants(widget.jobId, topMatches: topMatches);
  }

  String formatAppliedDate(String isoString) {
    try {
      return DateFormat('dd MMM yyyy').format(DateTime.parse(isoString));
    } catch (e) {
      return "—";
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new, color: Colors.black),
          onPressed: () => Get.back(),
        ),
        title: const Text(
          "Applicant List",
          style: TextStyle(
            color: Colors.black,
            fontSize: 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              "Please update each applicant’s status at every stage of the recruitment process.",
              style: TextStyle(fontSize: 14, color: Colors.black54),
            ),

            const SizedBox(height: 16),

            Obx(
              () => SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: false, label: Text("All applicants")),
                    ButtonSegment(value: true, label: Text("Top 50 matches")),
                  ],
                  selected: {controller.showTopMatches.value},
                  onSelectionChanged: (selection) => _open(selection.first),
                ),
              ),
            ),

            const SizedBox(height: 16),

            Expanded(
              child: Obx(() {
                final topMatches = controller.showTopMatches.value;
                if (controller.isLoading.value) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        if (topMatches) ...[
                          const SizedBox(height: 12),
                          const Text("Comparing applicants with this job…"),
                        ],
                      ],
                    ),
                  );
                }

                if (controller.venue.isEmpty) {
                  final message = controller.errorMessage.value.isNotEmpty
                      ? controller.errorMessage.value
                      : topMatches
                      ? "No applicants to rank. Applicants marked Unsuccessful or without an available pitch are not included."
                      : "No applications found";
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.black54),
                        ),
                        if (controller.errorMessage.value.isNotEmpty)
                          TextButton(
                            onPressed: controller.fetchApplicantList,
                            child: const Text("Try again"),
                          ),
                      ],
                    ),
                  );
                }

                /// ✅ MOBILE CARD LIST
                return ListView.builder(
                  // One extra row: the note above matches, or "Load more".
                  itemCount: controller.venue.length + 1,
                  itemBuilder: (context, row) {
                    if (topMatches && row == 0) {
                      final match = controller.venue.first.match;
                      return _topMatchesNote(
                        shown: controller.venue.length,
                        total: match?.totalApplicants,
                        isLimited: match?.isLimited ?? false,
                      );
                    }
                    if (!topMatches && row == controller.venue.length) {
                      return _loadMore(controller);
                    }
                    final applicant =
                        controller.venue[topMatches ? row - 1 : row];
                    final user = applicant.user;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.20),
                            blurRadius: 16,
                            spreadRadius: 4,
                            offset: const Offset(0, 0), // shadow on all sides
                          ),
                        ],
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          /// NAME
                          Text(
                            applicant.match == null
                                ? user.name
                                : "${applicant.match!.rank}. ${user.name}",
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          ApplicantEmail(user.email),

                          const SizedBox(height: 6),

                          if (applicant.match != null)
                            _matchDetails(applicant.match!),

                          _infoRow(
                            "Applied",
                            formatAppliedDate(applicant.createdAt),
                          ),

                          const SizedBox(height: 10),

                          /// DETAILS BUTTON
                          /// /// DETAILS + ANSWER ROW
                          Row(
                            children: [
                              /// View Details
                              TextButton(
                                onPressed: () {
                                  Get.to(
                                    () => CandidateDetailsScreen(
                                      applicant: applicant,
                                    ),
                                  );
                                },
                                style: TextButton.styleFrom(
                                  padding: EdgeInsets.zero,
                                  foregroundColor: Colors.blue,
                                ),
                                child: const Text(
                                  "View Details",
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                              ),

                              const Spacer(),

                              /// View Answer(s) — ONLY if backend has questions
                              if (applicant.answer.isNotEmpty)
                                InkWell(
                                  onTap: () {
                                    _showCustomQuestionDialog(
                                      context: context,
                                      answers: applicant.answer,
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(8),
                                      border: Border.all(
                                        color: Colors.grey.shade400,
                                      ),
                                    ),
                                    child: Text(
                                      applicant.answer.length == 1
                                          ? "View Answer"
                                          : "View Answers (${applicant.answer.length})",
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),

                          const Divider(height: 24),

                          /// CURRENT STATUS (read-only). The backend has no
                          /// "Received" status, so the default/empty state is
                          /// shown as "Application received" and is never a
                          /// selectable button.
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade200,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                "Status: ${applicationStatusLabel(applicant.status)}",
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),

                          /// STATUS BUTTONS
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              _statusBtn(
                                label: "Shortlisted",
                                isActive:
                                    applicant.status.toLowerCase() !=
                                    "shortlisted",
                                color: Colors.blue.shade100,
                                textColor: Colors.blue.shade900,
                                onTap:
                                    applicant.status.toLowerCase() !=
                                        "shortlisted"
                                    ? () {
                                        controller.statusUpdated(
                                          applicantId: applicant.id,
                                          status: "shortlisted",
                                        );
                                      }
                                    : null,
                              ),

                              _statusBtn(
                                label: "Unsuccessful",
                                isActive: !isUnsuccessfulApplicationStatus(
                                  applicant.status,
                                ),
                                color: Colors.red.shade100,
                                textColor: Colors.red.shade700,
                                onTap:
                                    !isUnsuccessfulApplicationStatus(
                                      applicant.status,
                                    )
                                    ? () {
                                        controller.statusUpdated(
                                          applicantId: applicant.id,
                                          status: "rejected",
                                        );
                                      }
                                    : null,
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _topMatchesNote({
  required int shown,
  required int? total,
  required bool isLimited,
}) {
  final count = total == null ? '$shown' : '$shown of $total';
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "Displaying the list of the top $count candidates ranked by how well their public profile matches the published role. Applicants you have already marked ‘unsuccessful’ are not included in this ranking.",
          style: const TextStyle(fontSize: 13, color: Colors.black54),
        ),
        if (isLimited)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              "AI matching is limited right now, so this ranking is less precise. Please try again later.",
              style: TextStyle(fontSize: 13, color: Colors.orange.shade900),
            ),
          ),
      ],
    ),
  );
}

Widget _loadMore(CompanyDetailsController controller) {
  return Obx(() {
    if (!controller.hasMoreApplicants.value) return const SizedBox.shrink();
    return Center(
      child: controller.isLoadingMore.value
          ? const Padding(
              padding: EdgeInsets.all(12),
              child: CircularProgressIndicator(),
            )
          : TextButton(
              onPressed: controller.loadMoreApplicants,
              child: const Text("Load more applicants"),
            ),
    );
  });
}

const _maxKeywords = 6;

Widget _matchDetails(ApplicantMatch match) {
  final extra = match.matchedKeywords.length - _maxKeywords;
  return Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "${match.score}% match",
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: Colors.green.shade800,
          ),
        ),
        if (match.matchedKeywords.isNotEmpty) ...[
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              for (final keyword in match.matchedKeywords.take(_maxKeywords))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    keyword,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.green.shade900,
                    ),
                  ),
                ),
              if (extra > 0)
                Text(
                  "+$extra more",
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
            ],
          ),
        ],
        if (match.missingKeywords.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            "Not in profile: ${match.missingKeywords.take(_maxKeywords).join(', ')}",
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
        ],
      ],
    ),
  );
}

/// LABEL + VALUE ROW
Widget _infoRow(String label, String value) {
  return Row(
    children: [
      SizedBox(
        width: 80,
        child: Text(
          "$label:",
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black54,
          ),
        ),
      ),
      Expanded(
        child: Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
      ),
    ],
  );
}

void _showCustomQuestionDialog({
  required BuildContext context,
  required List<Answer> answers,
}) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        "Custom Question Answers (${answers.length})",
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      content: SizedBox(
        width: double.maxFinite,
        // Bounded height so the ListView has a real extent and scrolls,
        // instead of the previous shrinkWrap+maxFinite combo that overflowed.
        height: (Get.height * 0.6).clamp(200.0, Get.height * 0.7),
        child: answers.isEmpty
            ? const Center(child: Text("No answers submitted"))
            : ListView.separated(
                itemCount: answers.length,
                separatorBuilder: (_, __) => const Divider(height: 24),
                itemBuilder: (context, index) {
                  final ans = answers[index];
                  final questionText =
                      (ans.question?.trim().isNotEmpty ?? false)
                      ? ans.question!.trim()
                      : "Question ${index + 1}";
                  final answerText = (ans.ans?.trim().isNotEmpty ?? false)
                      ? ans.ans!.trim()
                      : "No response";

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// QUESTION
                      Text(
                        "${index + 1}. $questionText",
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                      const SizedBox(height: 8),

                      /// ANSWER
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Text(
                          answerText,
                          style: const TextStyle(fontSize: 14, height: 1.4),
                        ),
                      ),
                    ],
                  );
                },
              ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text("Close"),
        ),
      ],
    ),
  );
}

Widget _statusBtn({
  required String label,
  required bool isActive,
  required Color color,
  required Color textColor,
  required VoidCallback? onTap,
}) {
  return InkWell(
    onTap: isActive ? onTap : null,
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isActive ? color : Colors.grey.shade200,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: isActive ? textColor : Colors.grey.shade400),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: isActive ? textColor : Colors.grey,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );
}
