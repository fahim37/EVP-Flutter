import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../controller/elevator_resume_controller.dart';

class OtherUrlsSection extends StatelessWidget {
  const OtherUrlsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ElevatorResumeController>();

    return Obx(() {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...List.generate(
            controller.otherUrlsList.length,
            (index) => Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      decoration: const InputDecoration(
                        labelText: 'Other URL',
                        hintText: 'Enter URL here',
                        border: OutlineInputBorder(),
                      ),
                      onChanged: (value) {
                        controller.otherUrlsList[index] = value;
                      },
                      validator: (value) =>
                          FormValidation.url(value, maxLength: 2048),
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      inputFormatters: FormValidation.limit(2048),
                      keyboardType: TextInputType.url,
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: () => controller.removeOtherUrl(index),
                    icon: const Icon(Icons.delete, color: Colors.red),
                    tooltip: 'Remove',
                  ),
                ],
              ),
            ),
          ),
          TextButton.icon(
            onPressed: controller.addOtherUrl,
            icon: const Icon(Icons.add),
            label: const Text('Add More'),
          ),
        ],
      );
    });
  }
}
