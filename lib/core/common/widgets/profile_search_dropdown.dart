import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A committed selection stays separate from the text used to search for it.
class SearchableDropdown extends StatefulWidget {
  const SearchableDropdown({
    super.key,
    required this.hint,
    required this.items,
    required this.value,
    required this.onChanged,
    this.allowCustom = false,
    this.maxLength,
  });

  final String hint;
  final List<String> items;
  final String? value;
  final ValueChanged<String?> onChanged;
  final bool allowCustom;
  final int? maxLength;

  @override
  State<SearchableDropdown> createState() => _SearchableDropdownState();
}

class _SearchableDropdownState extends State<SearchableDropdown> {
  late final TextEditingController _text;
  final FocusNode _focus = FocusNode();
  String? _selected;
  String _query = '';
  bool _open = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _selected = widget.value;
    _text = TextEditingController(text: widget.value ?? '');
    _focus.addListener(_focusChanged);
  }

  @override
  void didUpdateWidget(covariant SearchableDropdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      _selected = widget.value;
      if (_text.text != (widget.value ?? '')) _text.text = widget.value ?? '';
      _error = null;
    }
  }

  void _focusChanged() {
    if (!_focus.hasFocus) {
      if (widget.allowCustom) {
        final value = _text.text.trim();
        if (value != (_selected ?? '')) {
          _selected = value.isEmpty ? null : value;
          widget.onChanged(_selected);
        }
        _text.text = value;
      } else {
        _text.text = _selected ?? '';
      }
      if (mounted) setState(() => _open = false);
    }
  }

  void _select(String value) {
    _selected = value;
    _text.text = value;
    widget.onChanged(value);
    setState(() {
      _open = false;
      _error = null;
    });
    _focus.unfocus();
  }

  void _submit(String value) {
    final query = value.trim();
    if (widget.allowCustom) {
      _select(query);
      return;
    }
    final matches = widget.items.where(
      (item) => item.toLowerCase() == query.toLowerCase(),
    );
    if (matches.isNotEmpty) {
      _select(matches.first);
    } else if (query.isNotEmpty) {
      setState(() {
        _error = 'Please select ${widget.hint.toLowerCase()} from the list.';
        _open = true;
      });
      _focus.requestFocus();
    }
  }

  @override
  void dispose() {
    _focus.removeListener(_focusChanged);
    _focus.dispose();
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.items
        .where((item) => item.toLowerCase().contains(_query.toLowerCase()))
        .take(8)
        .toList();
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _text,
            focusNode: _focus,
            onTapAlwaysCalled: true,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              if (widget.maxLength != null)
                LengthLimitingTextInputFormatter(widget.maxLength),
            ],
            decoration: InputDecoration(
              hintText: widget.hint,
              errorText: _error,
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _text.text.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        _text.clear();
                        _selected = null;
                        widget.onChanged(null);
                        _focus.requestFocus();
                        setState(() {
                          _query = '';
                          _open = true;
                          _error = null;
                        });
                      },
                    ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
            onChanged: (value) {
              if (widget.allowCustom) {
                _selected = value;
                widget.onChanged(value);
              }
              setState(() {
                _query = value;
                _open = true;
                _error = null;
              });
            },
            onSubmitted: _submit,
            onEditingComplete: () {},
            onTap: () => setState(() {
              _query = '';
              _open = true;
            }),
          ),
          if (_open && filtered.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 4),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Material(
                color: Colors.white,
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  padding: EdgeInsets.zero,
                  itemCount: filtered.length,
                  itemBuilder: (context, index) => InkWell(
                    onTap: () => _select(filtered[index]),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      child: Text(filtered[index]),
                    ),
                  ),
                ),
              ),
            ),
          if (_open && widget.allowCustom && filtered.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'You can save the institution name you type.',
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ),
        ],
      ),
    );
  }
}
