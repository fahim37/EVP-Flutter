// lib/features/elevator/presentation/widgets/skills_section.dart

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:giveandtake/core/network/constants/api_constants.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controller/elevator_resume_controller.dart';

class SkillsSection extends StatefulWidget {
  const SkillsSection({super.key, this.loadSkills});
  final Future<List<String>> Function()? loadSkills;

  @override
  State<SkillsSection> createState() => _SkillsSectionState();
}

class _SkillsSectionState extends State<SkillsSection> {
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

  List<String> _filteredSkills = [];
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

  void _onTextChanged(String value, ElevatorResumeController controller) {
    final query = value.trim().toLowerCase();
    if (_allSkills.isNotEmpty) _error = null;

    if (query.isEmpty) {
      setState(() {
        _filteredSkills = [];
        _showSuggestions = false;
      });
      return;
    }

    final selected = controller.skillsList;

    setState(() {
      _filteredSkills = _allSkills
          .where(
            (s) =>
                s.toLowerCase().contains(query) &&
                !selected.contains(s), // already selected hole dekhabo na
          )
          .take(8)
          .toList();
      _showSuggestions = _filteredSkills.isNotEmpty;
    });
  }

  void _addSkillFromInput(ElevatorResumeController controller, String value) {
    final text = value.trim();
    if (text.isEmpty) return;

    final matches = _allSkills.where(
      (skill) => skill.toLowerCase() == text.toLowerCase(),
    );
    if (matches.isEmpty) {
      setState(() => _error = 'Please select a skill from the list.');
      return;
    }
    controller.addSkill(matches.first);
    _error = null;
    _skillController.clear();
    setState(() {
      _filteredSkills = [];
      _showSuggestions = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = Get.find<ElevatorResumeController>();

    return Column(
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
          controller: _skillController,
          focusNode: _focusNode,
          textInputAction: TextInputAction.done,
          onChanged: (value) => _onTextChanged(value, controller),
          onSubmitted: (value) => _addSkillFromInput(controller, value),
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
                      controller.addSkill(skill);
                      _skillController.clear();
                      setState(() {
                        _filteredSkills = [];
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
        Obx(() {
          if (controller.skillsList.isEmpty) {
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
            children: List.generate(controller.skillsList.length, (index) {
              final skill = controller.skillsList[index];
              return Chip(
                label: Text(skill),
                shape: const StadiumBorder(),
                backgroundColor: const Color(0xFFE5F0FF),
                labelStyle: const TextStyle(
                  color: Color(0xFF2563EB),
                  fontWeight: FontWeight.w500,
                ),
                deleteIcon: const Icon(Icons.close, size: 16),
                onDeleted: () => controller.removeSkill(index),
              );
            }),
          );
        }),
      ],
    );
  }
}
