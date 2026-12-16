import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/app_colors.dart';

/// The search bar used across the app, so job and people search look the same.
///
/// With [onTap] it is a button that opens a search screen. Otherwise it is an
/// editable field with a clear button, plus a search button when [onSearch] is
/// given.
class AppSearchBar extends StatefulWidget {
  const AppSearchBar({
    super.key,
    required this.hintText,
    this.controller,
    this.initialText = '',
    this.onChanged,
    this.onSearch,
    this.onTap,
    this.height = 56,
    this.maxLength = 200,
  });

  final String hintText;
  final TextEditingController? controller;

  /// Starting text when no [controller] is given.
  final String initialText;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onSearch;
  final VoidCallback? onTap;
  final double height;
  final int maxLength;

  @override
  State<AppSearchBar> createState() => _AppSearchBarState();
}

class _AppSearchBarState extends State<AppSearchBar> {
  static const _border = Color(0xFFE2E8F0);
  static const _hint = Color(0xFF64748B);
  static const _text = Color(0xFF0F172A);

  final _focus = FocusNode();
  TextEditingController? _ownController;

  TextEditingController get _controller =>
      widget.controller ??
      (_ownController ??= TextEditingController(text: widget.initialText));

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChanged);
  }

  void _onFocusChanged() => setState(() {});

  @override
  void dispose() {
    _focus.dispose();
    _ownController?.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged?.call('');
    _focus.requestFocus();
  }

  void _search() {
    _focus.unfocus();
    widget.onSearch?.call();
  }

  @override
  Widget build(BuildContext context) {
    final focused = _focus.hasFocus;
    final radius = BorderRadius.circular(16);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: widget.height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: radius,
        border: Border.all(
          color: focused ? AppColors.primaryBlue : _border,
          width: 1.2,
        ),
        boxShadow: [
          if (focused)
            BoxShadow(
              color: AppColors.primaryBlue.withValues(alpha: 0.14),
              spreadRadius: 4,
            ),
          const BoxShadow(
            color: Color(0x1A0F172A),
            blurRadius: 20,
            spreadRadius: -6,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: widget.onTap == null ? _field(focused) : _launcher(),
      ),
    );
  }

  Widget _launcher() {
    return Semantics(
      button: true,
      child: InkWell(
        onTap: widget.onTap,
        child: Row(
          children: [
            _leadingIcon(false),
            Expanded(
              child: Text(
                widget.hintText,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 15, color: _hint),
              ),
            ),
            const ExcludeSemantics(child: _SearchButton()),
          ],
        ),
      ),
    );
  }

  Widget _field(bool focused) {
    return Row(
      children: [
        _leadingIcon(focused),
        Expanded(
          child: TextField(
            controller: _controller,
            focusNode: _focus,
            onChanged: widget.onChanged,
            onSubmitted: (_) => _search(),
            textInputAction: TextInputAction.search,
            inputFormatters: [
              LengthLimitingTextInputFormatter(widget.maxLength),
            ],
            style: const TextStyle(fontSize: 15, color: _text),
            decoration: InputDecoration(
              isDense: true,
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              hintText: widget.hintText,
              hintMaxLines: 1,
              hintStyle: const TextStyle(fontSize: 15, color: _hint),
            ),
          ),
        ),
        ValueListenableBuilder<TextEditingValue>(
          valueListenable: _controller,
          builder: (context, value, _) => value.text.isEmpty
              ? const SizedBox(width: 12)
              : IconButton(
                  tooltip: 'Clear search',
                  onPressed: _clear,
                  icon: const Icon(Icons.close_rounded, size: 20, color: _hint),
                ),
        ),
        if (widget.onSearch != null) _SearchButton(onPressed: _search),
      ],
    );
  }

  Widget _leadingIcon(bool focused) => Padding(
    padding: const EdgeInsets.only(left: 16, right: 12),
    child: Icon(
      Icons.search_rounded,
      size: 22,
      color: focused ? AppColors.primaryBlue : _hint,
    ),
  );
}

class _SearchButton extends StatelessWidget {
  const _SearchButton({this.onPressed});

  /// Null when the whole bar is the button and this is only its visual cue.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    const icon = Icon(
      Icons.arrow_forward_rounded,
      size: 22,
      color: Colors.white,
    );
    return Padding(
      padding: const EdgeInsets.all(6),
      child: AspectRatio(
        aspectRatio: 1,
        child: Material(
          color: AppColors.primaryBlue,
          borderRadius: BorderRadius.circular(11),
          clipBehavior: Clip.antiAlias,
          child: onPressed == null
              ? icon
              : Tooltip(
                  message: 'Search',
                  child: InkWell(onTap: onPressed, child: icon),
                ),
        ),
      ),
    );
  }
}
