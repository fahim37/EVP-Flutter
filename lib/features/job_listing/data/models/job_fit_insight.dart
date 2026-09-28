class JobFitInsight {
  final double score;
  final String verdictCode;
  final String verdictMessage;
  final String aiSummary;
  final List<String> matchedSkills;
  final List<String> missingSkills;
  final List<String> jobSkills;
  final List<String> profileSkills;

  const JobFitInsight({
    required this.score,
    required this.verdictCode,
    required this.verdictMessage,
    required this.aiSummary,
    required this.matchedSkills,
    required this.missingSkills,
    required this.jobSkills,
    required this.profileSkills,
  });

  factory JobFitInsight.fromJson(dynamic json) {
    if (json is! Map) {
      return const JobFitInsight(
        score: 0,
        verdictCode: '',
        verdictMessage: '',
        aiSummary: '',
        matchedSkills: [],
        missingSkills: [],
        jobSkills: [],
        profileSkills: [],
      );
    }

    List<String> stringsFor(String key) {
      final value = json[key];
      if (value is! List) return const [];
      return value
          .whereType<Object>()
          .map((item) => item.toString().trim())
          .where((item) => item.isNotEmpty)
          .toList(growable: false);
    }

    final rawScore = json['score'];
    final score = rawScore is num
        ? rawScore.toDouble()
        : double.tryParse(rawScore?.toString() ?? '') ?? 0;

    return JobFitInsight(
      score: score.clamp(0, 100).toDouble(),
      verdictCode: json['verdictCode']?.toString() ?? '',
      verdictMessage: json['verdictMessage']?.toString() ?? '',
      aiSummary: json['aiSummary']?.toString() ?? '',
      matchedSkills: stringsFor('matchedSkills'),
      missingSkills: stringsFor('missingSkills'),
      jobSkills: stringsFor('jobSkills'),
      profileSkills: stringsFor('profileSkills'),
    );
  }
}
