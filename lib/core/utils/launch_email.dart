import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher.dart';

/// Starts an email to [email], or copies the address when no app can open it.
Future<void> launchEmail(String email) async {
  // Prefer opening Gmail web compose (works on devices without native mail client)
  final String encodedTo = Uri.encodeComponent(email);
  final Uri gmailWeb = Uri.parse(
    'https://mail.google.com/mail/?view=cm&fs=1&to=$encodedTo',
  );
  final Uri mailUri = Uri.parse('mailto:$email');

  try {
    // 1) Try Gmail web compose in external browser
    if (await canLaunchUrl(gmailWeb)) {
      await launchUrl(gmailWeb, mode: LaunchMode.externalApplication);
      return;
    }

    // 2) Fallback to native mail client via mailto
    if (await canLaunchUrl(mailUri)) {
      await launchUrl(mailUri, mode: LaunchMode.externalApplication);
      return;
    }

    // 3) Final fallback: copy email to clipboard and notify user
    await Clipboard.setData(ClipboardData(text: email));
    Get.snackbar(
      'Email copied',
      'Email address copied to clipboard: $email',
      snackPosition: SnackPosition.BOTTOM,
    );
  } catch (e) {
    // On any exception, copy to clipboard and notify
    await Clipboard.setData(ClipboardData(text: email));
    Get.snackbar(
      'Email copied',
      'Email address copied to clipboard: $email',
      snackPosition: SnackPosition.BOTTOM,
    );
  }
}
