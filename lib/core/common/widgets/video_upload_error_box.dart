import 'package:flutter/material.dart';

/// Shown under a video preview when the server rejected the upload (for
/// example the video is longer than the plan allows), with a clear button to
/// pick a different video instead of retrying the same one.
class VideoUploadErrorBox extends StatelessWidget {
  const VideoUploadErrorBox({
    super.key,
    required this.message,
    required this.onChooseAnother,
    this.enabled = true,
  });

  final String message;
  final VoidCallback onChooseAnother;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.error_outline, color: Colors.red.shade700, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  message,
                  style: TextStyle(
                    color: Colors.red.shade900,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            onPressed: enabled ? onChooseAnother : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade600,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            icon: const Icon(Icons.video_library_outlined, size: 18),
            label: const Text(
              'Choose a Different Video',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}

/// Turns a caught upload error into the message to show the user.
String videoUploadErrorText(Object error) {
  final text = error.toString().replaceFirst(RegExp(r'^Exception:\s*'), '');
  return text.trim().isEmpty ? 'Unable to upload video. Please try again.' : text;
}
