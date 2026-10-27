import 'package:flutter/material.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:giveandtake/core/utils/job_description_policy.dart';

/// Rich-text job description editor built on flutter_quill, shared by the
/// Create Job and Edit Job flows so both use the same formatting toolbar.
class JobDescriptionEditor extends StatefulWidget {
  final quill.QuillController controller;
  final double minHeight;
  final String placeholder;

  const JobDescriptionEditor({
    super.key,
    required this.controller,
    this.minHeight = 220,
    this.placeholder = 'Job Description',
  });

  @override
  State<JobDescriptionEditor> createState() => _JobDescriptionEditorState();
}

class _JobDescriptionEditorState extends State<JobDescriptionEditor> {
  bool Function(int, int, Object?)? _previous;

  @override
  void initState() {
    super.initState();
    _attach();
  }

  void _attach() {
    _previous = widget.controller.onReplaceText;
    widget.controller.onReplaceText = _allowEdit;
  }

  bool _allowEdit(int index, int length, Object? data) {
    if (_previous != null && !_previous!(index, length, data)) return false;
    if (data is! String) return true;
    final current = widget.controller.document.toPlainText();
    final end = (index + length).clamp(0, current.length);
    final next = current.replaceRange(
      index.clamp(0, current.length),
      end,
      data,
    );
    int count(String text) =>
        text.replaceAll(RegExp(r'\s+'), ' ').trim().length;
    return count(next) <= JobDescriptionPolicy.maxCharacters ||
        count(next) < count(current);
  }

  @override
  void didUpdateWidget(covariant JobDescriptionEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.onReplaceText = _previous;
      _attach();
    }
  }

  @override
  void dispose() {
    widget.controller.onReplaceText = _previous;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFAFAFA),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          quill.QuillSimpleToolbar(
            controller: widget.controller,
            config: const quill.QuillSimpleToolbarConfig(
              showFontFamily: false,
              showFontSize: false,
              showColorButton: false,
              showBackgroundColorButton: false,
              showClearFormat: false,
              showCodeBlock: false,
              showQuote: false,
              showIndent: false,
              showInlineCode: false,
              showSubscript: false,
              showSuperscript: false,
              showSearchButton: false,
              showListCheck: false,
              showDividers: false,
              toolbarSectionSpacing: 2,
            ),
          ),
          const Divider(height: 1),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: quill.QuillEditor.basic(
              controller: widget.controller,
              config: quill.QuillEditorConfig(
                placeholder: widget.placeholder,
                padding: EdgeInsets.zero,
                minHeight: widget.minHeight,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
