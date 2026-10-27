import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../controllers/edit_candidate_profile_controller.dart';
import 'searchable_dropdown.dart';

class EditExperienceFormSection extends StatelessWidget {
  final int index;

  const EditExperienceFormSection({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = Get.find<EditCandidateProfileController>();

    InputDecoration _inputDecoration(String label, String hint) =>
        InputDecoration(
          labelText: label,
          hintText: hint,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(8),
            borderSide: BorderSide(color: Colors.grey.shade300),
          ),
          focusedBorder: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(8)),
            borderSide: BorderSide(color: Color(0xFF2563EB)),
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 12,
          ),
        );

    return Obx(() {
      final exp = controller.experienceList[index];
      final bool currentlyWorking = exp['presentlyWorkHere'] ?? false;
      final String? selectedCountry = exp['country'];
      final String? selectedCity = exp['city'];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Job Title
          TextFormField(
            maxLength: 100,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            initialValue: exp['jobTitle'],
            decoration: _inputDecoration('Job Title', 'Job Title'),
            onChanged: (v) {
              exp['jobTitle'] = v;
              controller.experienceList.refresh();
            },
          ),
          const SizedBox(height: 12),

          // Company Name
          TextFormField(
            maxLength: 160,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            initialValue: exp['companyName'],
            decoration: _inputDecoration('Company Name', 'Company Name'),
            onChanged: (v) {
              exp['companyName'] = v;
              controller.experienceList.refresh();
            },
          ),
          const SizedBox(height: 12),

          // Country
          const Text('Country'),
          const SizedBox(height: 6),
          SearchableDropdown(
            hint: 'Country',
            items: controller.countries.toList(),
            value: selectedCountry,
            onChanged: (value) {
              exp['country'] = value;
              exp['city'] = null; // country change -> city reset
              controller.experienceList.refresh();
            },
          ),
          const SizedBox(height: 12),

          // City
          const Text('City'),
          const SizedBox(height: 6),
          SearchableDropdown(
            hint: 'City',
            items: controller.citiesForCountry(selectedCountry),
            value: selectedCity,
            onChanged: (value) {
              exp['city'] = value;
              controller.experienceList.refresh();
            },
          ),
          const SizedBox(height: 8),

          // Currently Working
          Row(
            children: [
              Checkbox(
                value: currentlyWorking,
                onChanged: (_) => controller.togglePresentlyWorkHere(index),
              ),
              const SizedBox(width: 4),
              const Text('Currently Working'),
            ],
          ),
          const SizedBox(height: 8),

          // Start Date
          const Text('Start Date'),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () => _selectDate(context, exp, 'startDate'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDisplayDate(exp['startDate']),
                    style: TextStyle(
                      color: (exp['startDate']?.toString().isEmpty ?? true)
                          ? Colors.grey
                          : Colors.black,
                    ),
                  ),
                  const Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // End Date (disabled if currently working)
          Text(
            'End Date${!currentlyWorking && (exp['companyName'] ?? '').toString().isNotEmpty && (exp['jobTitle'] ?? '').toString().isNotEmpty ? ' *' : ''}',
          ),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: currentlyWorking
                ? null
                : () => _selectDate(context, exp, 'endDate'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                border: Border.all(
                  color: currentlyWorking
                      ? Colors.grey.shade200
                      : Colors.grey.shade300,
                ),
                borderRadius: BorderRadius.circular(8),
                color: currentlyWorking ? Colors.grey.shade50 : Colors.white,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    _formatDisplayDate(exp['endDate']),
                    style: TextStyle(
                      color: currentlyWorking
                          ? Colors.grey.shade400
                          : (_parseDate(exp['endDate'] as String?) == null
                                ? Colors.grey
                                : Colors.black),
                    ),
                  ),
                  Icon(
                    Icons.calendar_today,
                    size: 18,
                    color: currentlyWorking
                        ? Colors.grey.shade300
                        : Colors.grey,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Job Description
          Text('Job Description', style: theme.textTheme.bodyMedium),
          const SizedBox(height: 6),
          TextFormField(
            maxLength: 1400,
            initialValue: exp['description'],
            maxLines: 4,
            minLines: 4,
            decoration: InputDecoration(
              hintText: 'Job Description',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(8)),
                borderSide: BorderSide(color: Color(0xFF2563EB)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            onChanged: (v) => exp['description'] = v,
          ),
          const SizedBox(height: 12),

          // Remove Experience
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              style: TextButton.styleFrom(
                backgroundColor: const Color(0xFFE11D48),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              onPressed: () => controller.removeExperience(index),
              child: const Text('Remove Experience'),
            ),
          ),
        ],
      );
    });
  }

  /// Parse date string to DateTime
  DateTime? _parseDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return null;
    try {
      // Try YYYY-MM-DD format first
      if (dateStr.contains('-')) {
        return DateTime.parse(dateStr);
      }
      // Fallback for other formats
      return null;
    } catch (e) {
      return null;
    }
  }

  /// Format DateTime to MM/YYYY display format
  String _formatDateToDisplay(DateTime date) {
    return '${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  /// Format DateTime to YYYY-MM-DD API format
  String _formatDateToApi(DateTime date) {
    return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
  }

  /// Format date string for display (MM/YYYY)
  String _formatDisplayDate(dynamic dateValue) {
    if (dateValue == null || (dateValue is String && dateValue.isEmpty)) {
      return 'MM/YYYY';
    }
    try {
      final date = _parseDate(dateValue.toString());
      if (date != null) {
        return _formatDateToDisplay(date);
      }
      return dateValue.toString();
    } catch (e) {
      return 'MM/YYYY';
    }
  }

  /// Date picker for YYYY-MM-DD format (API requirement)
  Future<void> _selectDate(
    BuildContext context,
    Map<String, dynamic> exp,
    String dateField,
  ) async {
    final controller = Get.find<EditCandidateProfileController>();
    final startDateStr = exp['startDate'] as String?;
    final endDateStr = exp['endDate'] as String?;

    DateTime? initialDate = DateTime.now();
    DateTime firstDate = DateTime(1990);
    DateTime lastDate = DateTime.now().add(const Duration(days: 365 * 10));

    // Parse existing dates
    final startDate = _parseDate(startDateStr);
    final endDate = _parseDate(endDateStr);

    // If selecting end date, ensure it can't be before start date
    if (dateField == 'endDate' && startDate != null) {
      firstDate = startDate;
      initialDate = endDate ?? DateTime.now();
    } else if (dateField == 'startDate' && endDate != null) {
      // If selecting start date when end date exists, limit last date to end date
      lastDate = endDate;
      initialDate = startDate ?? DateTime.now();
    } else if (dateField == 'startDate') {
      initialDate = startDate ?? DateTime.now();
    } else if (dateField == 'endDate') {
      initialDate = endDate ?? DateTime.now();
    }

    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
    );

    if (picked != null) {
      final formattedDate = _formatDateToApi(picked);
      exp[dateField] = formattedDate;
      controller.experienceList.refresh();
    }
  }
}
