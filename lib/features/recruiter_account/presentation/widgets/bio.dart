import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:flutter/material.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';

import '../controller/description_controller.dart';

class Bio extends StatelessWidget {
  const Bio({
    super.key,
    required TextEditingController descriptionTController,
    required this.descriptionController,
    this.isRequired = false,
  }) : _descriptionTController = descriptionTController;

  final TextEditingController _descriptionTController;
  final DescriptionController descriptionController;
  final bool isRequired;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: 'About me',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Color(0xFF000000),
            ),
            // children: [
            //   const TextSpan(
            //     text: ' *',
            //     style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            //   ),
            // ],
          ),
        ),

        SizedBox(height: 4),
        TextFormField(
          controller: _descriptionTController,
          maxLines: 8,
          minLines: 3,
          validator: (value) =>
              FormValidation.about(value, required: isRequired),
          inputFormatters: [AboutWordLimitFormatter()],
          onChanged: (value) {
            descriptionController.wordCount.value =
                descriptionController.countWords(value);
          },

          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFFAFAFA),
            hintText: 'Write your description (max 200 words)',
            hintStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w400,
              color: Color(0xFF787878),
            ),

            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              //  Makes it circular
              borderSide: BorderSide.none, // Removes border line
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              //Circular when enabled
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              // Circular when focused
              borderSide: BorderSide.none,
            ),
          ),
          autovalidateMode: AutovalidateMode.onUserInteraction,
        ),
        const SizedBox(height: 6),
        Obx(
              () =>
              Text(
                '${descriptionController.wordCount
                    .value} / ${descriptionController
                    .maxWords} words',
                style: TextStyle(
                  fontSize: 12,
                  color:
                  descriptionController.wordCount.value >
                      descriptionController.maxWords
                      ? Colors.red
                      : Colors.grey,
                ),
              ),
        ),
      ],
    );
  }
}