import 'package:flutter/material.dart';
import 'package:giveandtake/core/theme/input_decoration_extensions.dart';

class Name extends StatelessWidget {
  const Name({
    super.key,
    required TextEditingController firstNameTEController,
    required FocusNode firstNameFocusNode,
    required TextEditingController surNameTEController,
    required FocusNode surNameFocusNode,
  }) : _firstNameTEController = firstNameTEController,
       _firstNameFocusNode = firstNameFocusNode,
       _surNameTEController = surNameTEController,
       _surNameFocusNode = surNameFocusNode;

  final TextEditingController _firstNameTEController;
  final FocusNode _firstNameFocusNode;
  final TextEditingController _surNameTEController;
  final FocusNode _surNameFocusNode;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'First Name (20 characters max)*',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 6),
              TextFormField(
                maxLength: 20,
                controller: _firstNameTEController,
                focusNode: _firstNameFocusNode,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                decoration: context.primaryInputDecoration.copyWith(
                  hintText: "First Name",
                  hintStyle: TextStyle(
                    color: Color(0xFF787878),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
                validator: (value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'This field is required';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),

        SizedBox(width: 19),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Surname (40 characters max, optional)',
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
              ),
              SizedBox(height: 6),
              TextFormField(
                maxLength: 40,
                controller: _surNameTEController,
                keyboardType: TextInputType.name,
                focusNode: _surNameFocusNode,
                textInputAction: TextInputAction.next,
                decoration: context.primaryInputDecoration.copyWith(
                  hintText: "Surname",
                  hintStyle: TextStyle(
                    color: Color(0xFF787878),
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
