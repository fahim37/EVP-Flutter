import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Save and Cancel, fixed at the bottom of every profile edit screen.
class FormActionBar extends StatelessWidget {
  const FormActionBar({
    super.key,
    required this.saving,
    required this.onSave,
    required this.onCancel,
    this.enabled = true,
    this.saveLabel = 'Save',
  });

  final bool saving;
  final bool enabled;
  final VoidCallback onSave;
  final VoidCallback onCancel;
  final String saveLabel;

  static const _blue = Color(0xFF2B7FD0);

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
    return Material(
      color: Colors.white,
      elevation: 8,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: OutlinedButton(
                    onPressed: saving ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _blue,
                      side: const BorderSide(color: _blue),
                      shape: shape,
                    ),
                    child: const Text('Cancel', style: _label),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: SizedBox(
                  height: 48,
                  child: ElevatedButton(
                    onPressed: saving || !enabled ? null : onSave,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _blue,
                      foregroundColor: Colors.white,
                      disabledBackgroundColor: _blue.withValues(alpha: 0.6),
                      shape: shape,
                    ),
                    child: saving
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Text(saveLabel, style: _label, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static const _label = TextStyle(fontSize: 15, fontWeight: FontWeight.w600);
}

/// Explains why saving failed, unless a message is already on screen.
void showSaveError(BuildContext context, String message) {
  if (Get.isSnackbarOpen) return;
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Shows every field error in the form and scrolls to the topmost one, since
/// Save stays on screen while the problem may be far above it. Returns whether
/// the form has an invalid field.
bool revealFirstInvalidField(GlobalKey<FormState> formKey) {
  final invalid = formKey.currentState?.validateGranularly() ?? const {};
  BuildContext? first;
  var top = double.infinity;
  for (final field in invalid) {
    final box = field.context.findRenderObject();
    if (box is! RenderBox || !box.attached) continue;
    final y = box.localToGlobal(Offset.zero).dy;
    if (y < top) {
      top = y;
      first = field.context;
    }
  }
  if (first != null) {
    Scrollable.ensureVisible(
      first,
      alignment: 0.25,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }
  return invalid.isNotEmpty;
}
