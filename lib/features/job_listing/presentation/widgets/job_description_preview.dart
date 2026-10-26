import 'package:flutter/material.dart';
import '../../../../core/utils/job_card_display.dart';

class JobDescriptionPreview extends StatefulWidget {
  const JobDescriptionPreview({super.key, this.description});
  final String? description;
  @override
  State<JobDescriptionPreview> createState() => _JobDescriptionPreviewState();
}

class _JobDescriptionPreviewState extends State<JobDescriptionPreview> {
  bool expanded = false;
  @override
  void didUpdateWidget(covariant JobDescriptionPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.description != widget.description) expanded = false;
  }

  @override
  Widget build(BuildContext context) {
    final text = jobDescriptionText(widget.description);
    if (text.isEmpty) return const SizedBox.shrink();
    const style = TextStyle(fontSize: 13, color: Colors.black87, height: 1.4);
    return LayoutBuilder(
      builder: (context, constraints) {
        final painter = TextPainter(
          text: TextSpan(text: text, style: style),
          maxLines: 4,
          textDirection: Directionality.of(context),
          textScaler: MediaQuery.textScalerOf(context),
        )..layout(maxWidth: constraints.maxWidth);
        final overflows = painter.didExceedMaxLines;
        painter.dispose();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              text,
              style: style,
              maxLines: expanded ? null : 4,
              overflow: expanded ? TextOverflow.visible : TextOverflow.ellipsis,
            ),
            if (overflows)
              TextButton(
                onPressed: () => setState(() => expanded = !expanded),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  minimumSize: const Size(0, 32),
                  alignment: Alignment.centerLeft,
                ),
                child: Text(
                  expanded ? 'See less' : 'See more',
                  style: const TextStyle(decoration: TextDecoration.underline),
                ),
              ),
          ],
        );
      },
    );
  }
}
