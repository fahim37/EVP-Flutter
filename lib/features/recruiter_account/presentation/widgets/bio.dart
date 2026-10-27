import 'package:giveandtake/core/common/widgets/about_word_counter.dart';
import 'package:giveandtake/core/utils/form_validation.dart';
import 'package:flutter/material.dart';

import '../controller/description_controller.dart';

class Bio extends StatelessWidget {
  const Bio({
    super.key,
    required TextEditingController descriptionTController,
    required this.descriptionController,
    this.label = 'About Me',
  }) : _descriptionTController = descriptionTController;

  final TextEditingController _descriptionTController;
  final DescriptionController descriptionController;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label.contains('*') ? label : '$label *',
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
          maxLength: 1400,
          controller: _descriptionTController,
          maxLines: 8,
          minLines: 3,
          validator: FormValidation.about,
          inputFormatters: [AboutCharacterLimitFormatter()],
          onChanged: (value) {
            descriptionController.characterCount.value = descriptionController
                .countCharacters(value);
          },

          decoration: InputDecoration(
            filled: true,
            fillColor: const Color(0xFFFAFAFA),
            hintText: label.replaceAll('*', '').trim(),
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
        AboutCharacterCounter(controller: _descriptionTController),
      ],
    );
  }
}
