/// A card the API asks the chat to show under an answer. The API fills it from
/// the database; see chatbotCards.ts in the backend.
sealed class ChatbotCard {
  const ChatbotCard();

  /// Null for a card this version can't show, so a newer API never breaks it.
  static ChatbotCard? fromJson(dynamic json) {
    if (json is! Map) return null;
    switch (json['type']) {
      case 'plans':
        // Recruiter and company packages aren't sold in the app.
        if (json['audience'] != 'candidate') return null;
        final plans = _list(json['plans'], ChatbotPlan.fromJson);
        return plans.isEmpty ? null : ChatbotPlansCard(plans);
      case 'jobs':
        final jobs = _list(json['jobs'], ChatbotJob.fromJson);
        final total = json['total'];
        return jobs.isEmpty
            ? null
            : ChatbotJobsCard(
                jobs: jobs,
                matched: json['matched'] == true,
                total: total is num ? total.toInt() : jobs.length,
              );
      case 'page':
        final href = _text(json['href']);
        final title = _text(json['title']);
        return href == null || title == null
            ? null
            : ChatbotPageCard(
                href: href,
                title: title,
                text: _text(json['text']) ?? '',
                button: _text(json['button']) ?? 'Open',
              );
      default:
        return null;
    }
  }

  static List<ChatbotCard> listFromJson(dynamic json) => _list(json, fromJson);
}

class ChatbotPlansCard extends ChatbotCard {
  const ChatbotPlansCard(this.plans);
  final List<ChatbotPlan> plans;
}

class ChatbotJobsCard extends ChatbotCard {
  const ChatbotJobsCard({
    required this.jobs,
    required this.matched,
    required this.total,
  });
  final List<ChatbotJob> jobs;

  /// False when nothing fitted the search and these are the latest jobs.
  final bool matched;
  final int total;
}

class ChatbotPageCard extends ChatbotCard {
  const ChatbotPageCard({
    required this.href,
    required this.title,
    required this.text,
    required this.button,
  });
  final String href;
  final String title;
  final String text;
  final String button;
}

class ChatbotPlan {
  const ChatbotPlan({
    required this.title,
    required this.price,
    required this.localPrices,
    required this.features,
    this.valid,
  });

  final String title;

  /// In US dollars.
  final double price;
  final Map<String, double> localPrices;
  final List<String> features;
  final String? valid;

  static ChatbotPlan? fromJson(dynamic json) {
    final title = json is Map ? _text(json['title']) : null;
    if (title == null || json['price'] is! num) return null;
    final local = json['localPrices'];
    return ChatbotPlan(
      title: title,
      price: (json['price'] as num).toDouble(),
      localPrices: {
        if (local is Map)
          for (final entry in local.entries)
            if (entry.value is num && entry.value > 0)
              '${entry.key}': (entry.value as num).toDouble(),
      },
      features: _list(json['features'], _text),
      valid: _text(json['valid']),
    );
  }

  static const _symbols = {
    'USD': r'$',
    'GBP': '£',
    'EUR': '€',
    'CAD': r'CA$',
    'AUD': r'A$',
  };

  /// The price in [currency], or in US dollars when the plan has none.
  String priceLabel(String currency) {
    if (price == 0) return 'Free';
    final local = localPrices[currency];
    return local == null
        ? '${_symbols['USD']}${price.toStringAsFixed(2)}'
        : '${_symbols[currency] ?? '$currency '}${local.toStringAsFixed(2)}';
  }

  String get period => price == 0
      ? ''
      : valid == 'yearly'
      ? '/ year'
      : '/ month';
}

class ChatbotJob {
  const ChatbotJob({
    required this.id,
    required this.title,
    this.company,
    this.logo,
    this.location,
    this.locationType,
    this.employmentType,
    this.salary,
  });

  final String id;
  final String title;
  final String? company;
  final String? logo;
  final String? location;
  final String? locationType;
  final String? employmentType;
  final String? salary;

  static ChatbotJob? fromJson(dynamic json) {
    final id = json is Map ? _text(json['id']) : null;
    final title = json is Map ? _text(json['title']) : null;
    if (id == null || title == null) return null;
    return ChatbotJob(
      id: id,
      title: title,
      company: _text(json['company']),
      logo: _text(json['logo']),
      location: _text(json['location']),
      locationType: _text(json['locationType']),
      employmentType: _text(json['employmentType']),
      salary: _text(json['salary']),
    );
  }

  /// One line for the chat history, so "tell me about the first one" works.
  String get summary =>
      [title, company, location, salary].whereType<String>().join(', ');
}

String? _text(dynamic value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

List<T> _list<T extends Object>(dynamic json, T? Function(dynamic) parse) =>
    json is List ? json.map(parse).whereType<T>().toList() : <T>[];

const _euroCountries = {
  'AT', 'BE', 'BG', 'HR', 'CY', 'EE', 'FI', 'FR', 'DE', 'GR', 'IE', 'IT', //
  'LV', 'LT', 'LU', 'MT', 'NL', 'PT', 'SK', 'SI', 'ES',
};

/// The currency to quote for a phone's region. The store shows the final price.
String chatbotCurrency(String? countryCode) => switch (countryCode) {
  'GB' || 'GG' || 'JE' || 'IM' => 'GBP',
  'CA' => 'CAD',
  'AU' => 'AUD',
  final code when _euroCountries.contains(code) => 'EUR',
  _ => 'USD',
};
