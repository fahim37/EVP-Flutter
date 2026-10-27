import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/elevator_resume_controller.dart';

class AwardsFormSection extends StatelessWidget {
  final int index;
  const AwardsFormSection({super.key, required this.index});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ElevatorResumeController>();

    return Obx(() {
      final award = controller.awardsList[index];
      final String? selectedDate = award['year'];

      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (index == 0) ...[
            const Text(
              'Awards & Honours',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
          ],
          if (index > 0) ...[Divider(thickness: 2), const SizedBox(height: 16)],
          TextFormField(
            decoration: const InputDecoration(
              labelText: 'Award Title*',
              hintText: 'Award Title',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              award['title'] = value;
            },
            controller: TextEditingController(text: award['title'] ?? '')
              ..selection = TextSelection.collapsed(
                offset: (award['title'] ?? '').length,
              ),
            validator: (value) =>
                FormValidation.text(value, 'Title', maxLength: 150),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            inputFormatters: FormValidation.limit(150),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: TextFormField(
                  decoration: const InputDecoration(
                    labelText: 'Program Name*',
                    hintText: 'Program Name',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (value) {
                    award['programName'] = value;
                  },
                  controller:
                      TextEditingController(text: award['programName'] ?? '')
                        ..selection = TextSelection.collapsed(
                          offset: (award['programName'] ?? '').length,
                        ),
                  validator: (value) => FormValidation.text(
                    value,
                    'Program name',
                    maxLength: 150,
                  ),
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  inputFormatters: FormValidation.limit(150),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: GestureDetector(
                  onTap: () => _selectDate(context, award),
                  child: AbsorbPointer(
                    child: TextField(
                      maxLength: 254,
                      buildCounter:
                          (
                            _, {
                            required currentLength,
                            required isFocused,
                            maxLength,
                          }) => null,
                      decoration: InputDecoration(
                        labelText: 'Program Date*',
                        hintText: 'Program Date',
                        suffixIcon: const Icon(Icons.calendar_today, size: 20),
                        border: const OutlineInputBorder(),
                      ),
                      controller: TextEditingController(
                        text: selectedDate ?? '',
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Text('Award Short Description*'),
          const SizedBox(height: 8),
          TextFormField(
            maxLines: 5,
            decoration: const InputDecoration(
              hintText: 'Award Short Description',
              border: OutlineInputBorder(),
            ),
            onChanged: (value) {
              award['description'] = value;
            },
            controller: TextEditingController(text: award['description'] ?? '')
              ..selection = TextSelection.collapsed(
                offset: (award['description'] ?? '').length,
              ),
            validator: (value) =>
                FormValidation.text(value, 'Description', maxLength: 500),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            inputFormatters: FormValidation.limit(500),
          ),
          if (index > 0) ...[
            const SizedBox(height: 16),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () {
                  controller.removeAward(index);
                },
                icon: const Icon(Icons.delete, color: Colors.red),
                label: const Text(
                  'Remove',
                  style: TextStyle(color: Colors.red),
                ),
              ),
            ),
          ],
        ],
      );
    });
  }

  /// Date picker for YYYY-MM-DD format (API requirement)
  Future<void> _selectDate(
    BuildContext context,
    Map<String, dynamic> award,
  ) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(1990),
      lastDate: DateTime.now().add(const Duration(days: 365 * 10)),
    );

    if (picked != null) {
      // Format as YYYY-MM-DD (ISO 8601 date format required by API)
      final year = picked.year.toString();
      final month = picked.month.toString().padLeft(2, '0');
      final day = picked.day.toString().padLeft(2, '0');
      final formattedDate = '$year-$month-$day';

      award['year'] = formattedDate;
      Get.find<ElevatorResumeController>().awardsList.refresh();
    }
  }
}
