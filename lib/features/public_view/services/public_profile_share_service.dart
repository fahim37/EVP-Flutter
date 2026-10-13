import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/network/constants/api_constants.dart';

class PublicProfileShareService {
  static Future<void> share({
    required BuildContext context,
    required String path,
    required String slug,
    required String name,
  }) async {
    if (slug.trim().isEmpty) return;
    final url = '${ApiConstants.webBaseUrl}/$path/${Uri.encodeComponent(slug)}';
    final label = name.trim().isEmpty ? 'this profile' : name.trim();
    final box = context.findRenderObject();
    final origin = box is RenderBox && box.hasSize
        ? (box.localToGlobal(Offset.zero) & box.size).intersect(
            Offset.zero & MediaQuery.sizeOf(context),
          )
        : null;

    try {
      await Share.share(
        'Check out $label on EVPitch:\n$url',
        subject: 'EVPitch profile',
        sharePositionOrigin: origin,
      );
    } catch (_) {
      if (!context.mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Share profile'),
          content: SelectableText(url),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: url));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Copy link'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }
}
