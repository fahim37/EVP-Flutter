import 'package:flutter/material.dart';
import 'package:giveandtake/core/utils/form_validation.dart';

class CustomTextField extends StatefulWidget {
  final String label;
  final String hintText;
  final TextEditingController? controller;
  final TextInputType keyboardType;
  final int maxLines;
  final bool isRequired;
  final int? maxLength;
  final bool isNumeric;

  final VoidCallback? onTap; // ⬅ NEW
  final bool readOnly; // ⬅ NEW

  // Styling
  final double fontSize;
  final Color labelColor;
  final Color hintColor;
  final Color borderColor;
  final Color focusedBorderColor;
  final Color backgroundColor;
  final double borderRadius;

  const CustomTextField({
    super.key,
    required this.label,
    required this.hintText,
    this.controller,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.isRequired = false,
    this.maxLength,
    this.isNumeric = false,
    this.onTap, // ⬅ NEW
    this.readOnly = false, // ⬅ NEW
    this.fontSize = 12,
    this.labelColor = const Color(0xFF2A2A2A),
    this.hintColor = const Color(0xFF707070),
    this.borderColor = const Color(0xFF484848),
    this.focusedBorderColor = Colors.blue,
    this.backgroundColor = Colors.white,
    this.borderRadius = 8,
  });

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  late TextEditingController _controller;
  late bool _isLocalController;

  @override
  void initState() {
    super.initState();
    if (widget.controller != null) {
      _controller = widget.controller!;
      _isLocalController = false;
    } else {
      _controller = TextEditingController();
      _isLocalController = true;
    }
  }

  @override
  void didUpdateWidget(covariant CustomTextField oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller == widget.controller) return;

    if (_isLocalController) {
      _controller.dispose();
    }

    if (widget.controller != null) {
      _controller = widget.controller!;
      _isLocalController = false;
    } else {
      _controller = TextEditingController();
      _isLocalController = true;
    }
  }

  @override
  void dispose() {
    if (_isLocalController) _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            (widget.isRequired ||
                        widget.keyboardType == TextInputType.emailAddress ||
                        widget.label == 'Email') &&
                    !widget.label.contains('*')
                ? "${FormValidation.fieldLabel(widget.label)} *"
                : FormValidation.fieldLabel(widget.label),
            style: TextStyle(
              fontSize: widget.fontSize,
              fontWeight: FontWeight.w400,
              color: widget.labelColor,
            ),
          ),
          const SizedBox(height: 6),

          TextFormField(
            controller: _controller,
            keyboardType: widget.isNumeric
                ? const TextInputType.numberWithOptions(decimal: true)
                : widget.keyboardType,
            maxLines: widget.maxLines,
            readOnly: widget.readOnly, // ⬅ NEW
            onTap: widget.onTap, // ⬅ NEW

            autovalidateMode: AutovalidateMode.onUserInteraction,
            inputFormatters: widget.isNumeric
                ? FormValidation.amountFormatters(
                    maxLength: widget.maxLength ?? 50,
                  )
                : FormValidation.limit(
                    (widget.keyboardType == TextInputType.emailAddress ||
                                widget.label == 'Email'
                            ? 254
                            : widget.maxLength) ??
                        FormValidation.fieldLimit(widget.label) ??
                        (widget.maxLines > 1 ? 1400 : 254),
                  ),
            validator: (value) => widget.isNumeric
                ? FormValidation.amount(
                    value,
                    maxLength: widget.maxLength ?? 50,
                  )
                : widget.keyboardType == TextInputType.emailAddress ||
                      widget.label == 'Email'
                ? FormValidation.email(
                    value,
                    maxLength:
                        widget.maxLength ??
                        FormValidation.fieldLimit(widget.label),
                  )
                : FormValidation.text(
                    value,
                    widget.label,
                    required: widget.isRequired,
                    maxLength:
                        widget.maxLength ??
                        FormValidation.fieldLimit(widget.label),
                  ),

            style: TextStyle(
              fontSize: widget.fontSize,
              color: const Color(0xFF2A2A2A),
            ),

            decoration: InputDecoration(
              counterText: widget.maxLines > 1 ? null : '',
              hintText: widget.hintText,
              hintStyle: TextStyle(
                fontSize: widget.fontSize,
                color: widget.hintColor,
              ),
              filled: true,
              fillColor: widget.backgroundColor,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                borderSide: BorderSide(color: widget.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(widget.borderRadius),
                borderSide: BorderSide(
                  color: widget.focusedBorderColor,
                  width: 2,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
