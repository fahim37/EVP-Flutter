String normalizeSkill(String value) =>
    value.trim().replaceAll(RegExp(r'\s+'), ' ');
String skillIdentity(String value) => normalizeSkill(value).toLowerCase();

bool hasSkill(Iterable<String> selected, String value) =>
    selected.any((skill) => skillIdentity(skill) == skillIdentity(value));

String? skillInputError(Iterable<String> selected, String value) {
  if (value.length > 100) return 'Each skill can be at most 100 characters.';
  if (normalizeSkill(value).isNotEmpty &&
      !hasSkill(selected, value) &&
      selected.length >= 30) {
    return 'You can add at most 30 skills.';
  }
  return null;
}

/// Lets the owning form commit the visible picker input before it validates.
/// The picker owns its controllers and detaches its callback when disposed.
class SkillDraft {
  Object? _owner;
  bool Function()? _commit;

  void attach(Object owner, bool Function() commit) {
    _owner = owner;
    _commit = commit;
  }

  void detach(Object owner) {
    if (identical(_owner, owner)) {
      _owner = null;
      _commit = null;
    }
  }

  bool commit() => _commit?.call() ?? true;
}
