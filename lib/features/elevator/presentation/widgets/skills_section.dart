// lib/features/elevator/presentation/widgets/skills_section.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:giveandtake/core/network/constants/api_constants.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/elevator_resume_controller.dart';

class SkillsSection extends StatelessWidget {
  const SkillsSection({super.key, this.loadSkills});
  final Future<List<String>> Function()? loadSkills;

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ElevatorResumeController>();
    return Obx(
      () => CandidateSkillsPicker(
        loadSkills: loadSkills,
        selectedSkills: controller.skillsList.toList(),
        onAdd: controller.addSkill,
        onRemove: (skill) =>
            controller.removeSkill(controller.skillsList.indexOf(skill)),
      ),
    );
  }
}

class CandidateSkillsPicker extends StatefulWidget {
  const CandidateSkillsPicker({
    super.key,
    this.loadSkills,
    required this.selectedSkills,
    required this.onAdd,
    required this.onRemove,
  });
  final Future<List<String>> Function()? loadSkills;
  final List<String> selectedSkills;
  final ValueChanged<String> onAdd;
  final ValueChanged<String> onRemove;

  @override
  State<CandidateSkillsPicker> createState() => _SkillsSectionState();
}

class _SkillsSectionState extends State<CandidateSkillsPicker> {
  final TextEditingController _skillController = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  List<String> _allSkills = [];
  bool _loading = true;
  String? _error;

  Future<void> _loadSkills() async {
    try {
      final List<String> skills;
      if (widget.loadSkills != null) {
        skills = await widget.loadSkills!();
      } else {
        final response = await http
            .get(Uri.parse('${ApiConstants.baseUrl}/skill'))
            .timeout(const Duration(seconds: 15));
        if (response.statusCode != 200) {
          throw Exception('Could not load skills');
        }
        final data = jsonDecode(response.body)['data'] as List;
        skills = data
            .whereType<Map>()
            .map((item) => item['name'])
            .whereType<String>()
            .where((name) => name.trim().isNotEmpty)
            .toList();
      }
      if (!mounted) return;
      setState(() {
        _allSkills = skills;
        _loading = false;
        _error = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'Skills could not be loaded. Please try again.';
      });
    }
  }

  List<String> get _filteredSkills {
    final query = _skillController.text.trim().toLowerCase();
    if (query.isEmpty) return [];
    return _allSkills
        .where(
          (skill) =>
              skill.toLowerCase().contains(query) &&
              !widget.selectedSkills.any(
                (selected) => selected.toLowerCase() == skill.toLowerCase(),
              ),
        )
        .take(8)
        .toList();
  }

  bool _showSuggestions = false;

  @override
  void initState() {
    super.initState();
    _loadSkills();

    _focusNode.addListener(() {
      if (!_focusNode.hasFocus) {
        setState(() {
          _showSuggestions = false;
        });
      }
    });
  }

  @override
  void dispose() {
    _skillController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onTextChanged(String value) {
    setState(() {
      if (!_loading && _allSkills.isNotEmpty) _error = null;
      _showSuggestions = value.trim().isNotEmpty;
    });
  }

  void _addSkillFromInput(String value) {
    final text = value.trim();
    if (text.isEmpty) return;

    final matches = _allSkills.where(
      (skill) => skill.toLowerCase() == text.toLowerCase(),
    );
    if (matches.isEmpty) {
      setState(() => _error = 'Please select a skill from the list.');
      return;
    }
    widget.onAdd(matches.first);
    _error = null;
    _skillController.clear();
    setState(() {
      _showSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return TextFieldTapRegion(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // label "Skills*"
          Text(
            'Skills*',
            style: theme.textTheme.bodyMedium?.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),

          // search & add field
          TextField(
            maxLength: 254,
            buildCounter:
                (_, {required currentLength, required isFocused, maxLength}) =>
                    null,
            controller: _skillController,
            focusNode: _focusNode,
            textInputAction: TextInputAction.done,
            onChanged: _onTextChanged,
            onSubmitted: _addSkillFromInput,
            onEditingComplete: () {},
            onTap: () => setState(() => _showSuggestions = true),
            decoration: InputDecoration(
              prefixIcon: Icon(Icons.search, color: Colors.grey[500]),
              hintText:
                  'Search and add skills (e.g., Java, Python, React, JavaScript)',
              hintStyle: TextStyle(color: Colors.grey[500], fontSize: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: BorderSide(color: Colors.grey.shade300),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(8),
                borderSide: const BorderSide(color: Color(0xFF2563EB)),
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
            ),
          ),

          const SizedBox(height: 4),
          if (_loading) const Text('Loading skills...'),
          if (_error != null)
            Text(_error!, style: const TextStyle(color: Colors.red)),
          if (!_loading && _allSkills.isEmpty)
            TextButton(
              onPressed: () {
                setState(() => _loading = true);
                _loadSkills();
              },
              child: const Text('Retry loading skills'),
            ),
          if (!_loading &&
              _error == null &&
              _skillController.text.trim().isNotEmpty &&
              _filteredSkills.isEmpty)
            const Text(
              'No matching skills. Please select a skill from the list.',
            ),

          // suggestion list (textfield er niche)
          if (_showSuggestions && _filteredSkills.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 200),
              child: Material(
                elevation: 2,
                borderRadius: BorderRadius.circular(8),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _filteredSkills.length,
                  itemBuilder: (context, index) {
                    final skill = _filteredSkills[index];
                    return ListTile(
                      dense: true,
                      title: Text(skill),
                      onTap: () {
                        widget.onAdd(skill);
                        _skillController.clear();
                        setState(() {
                          _showSuggestions = false;
                        });
                      },
                    );
                  },
                ),
              ),
            ),

          const SizedBox(height: 8),

          // chips / empty message
          Builder(
            builder: (context) {
              if (widget.selectedSkills.isEmpty) {
                return Text(
                  'No skills selected. Start typing to search and add skills.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: Colors.grey[600],
                  ),
                );
              }

              return Wrap(
                spacing: 8,
                runSpacing: 4,
                children: List.generate(widget.selectedSkills.length, (index) {
                  final skill = widget.selectedSkills[index];
                  return Chip(
                    label: Text(skill),
                    shape: const StadiumBorder(),
                    backgroundColor: const Color(0xFFE5F0FF),
                    labelStyle: const TextStyle(
                      color: Color(0xFF2563EB),
                      fontWeight: FontWeight.w500,
                    ),
                    deleteIcon: const Icon(Icons.close, size: 16),
                    onDeleted: () => widget.onRemove(skill),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }
}
