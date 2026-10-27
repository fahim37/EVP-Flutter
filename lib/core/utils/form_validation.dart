import 'package:flutter/services.dart';

/// Rules copied from evpitch-frontend's form schemas. Free text stays free text:
/// names are character-restricted only on registration, and postal codes may
/// contain letters. Shared identity/title limits also apply when editing.
class FormValidation {
  static int? fieldLimit(String label) {
    final key = label.replaceAll(RegExp(r'[^a-zA-Z]'), '').toLowerCase();
    return const <String, int>{
          'firstname': 20,
          'lastname': 40,
          'surname': 40,
          'surename': 40,
          'companyname': 160,
          'company': 160,
          'jobtitle': 100,
          'currentposition': 100,
          'position': 100,
          'email': 254,
          'emailaddress': 254,
          'cemail': 254,
          'about': 1400,
          'aboutme': 1400,
          'aboutus': 1400,
          'aboutsection': 1400,
          'bio': 1400,
          'jobdescription': 1400,
          'description': 1400,
          'awardshortdescription': 500,
          'subject': 50,
          'yourmessage': 500,
          'message': 500,
          'country': 100,
          'city': 100,
          'zipcode': 20,
          'zip': 20,
          'industry': 100,
          'department': 100,
          'role': 100,
          'institution': 150,
          'institutename': 150,
          'degree': 100,
          'fieldofstudy': 100,
          'title': 150,
          'programname': 150,
          'programmename': 150,
          'language': 50,
          'certification': 100,
          'url': 2048,
          'website': 200,
          'companywebsite': 200,
          'phonenumber': 50,
          'phone': 50,
          'question': 500,
        }[key] ??
        254;
  }

  static String fieldLabel(String label) {
    return label;
  }

  static const aboutCharacterLimit = 1400;
  static const aboutLimitMessage =
      'About section can be at most 1400 characters';
  static const contactMessageCharacterLimit = 500;
  static const contactMessageLimitMessage =
      'Message can be at most 500 characters';
  static const contactSubjectCharacterLimit = 50;
  static const contactSubjectLimitMessage =
      'Subject can be at most 50 characters';

  static int wordCount(String text) => RegExp(r'\S+').allMatches(text).length;

  static String? text(
    String? value,
    String label, {
    bool required = false,
    int? maxLength,
    int? minLength,
  }) {
    final text = (value ?? '').trim();
    if (required && text.isEmpty) return '$label is required';
    if (text.isEmpty) return null;
    if (minLength != null && text.length < minLength) {
      return '$label must be at least $minLength characters.';
    }
    maxLength ??= fieldLimit(label) ?? 254;
    if ((value ?? '').length > maxLength) {
      return '$label can be at most $maxLength characters';
    }
    return null;
  }

  static String? email(String? value, {int? maxLength}) {
    final text = (value ?? '').trim();
    // The z.string().email() pattern used by the web profile schemas.
    if (!RegExp(
      r"^(?!\.)(?!.*\.\.)([A-Za-z0-9_'+\-\.]*)[A-Za-z0-9_+-]@([A-Za-z0-9][A-Za-z0-9\-]*\.)+[A-Za-z]{2,}$",
    ).hasMatch(text)) {
      return 'Invalid email address';
    }
    return FormValidation.text(text, 'Email', maxLength: 254);
  }

  static String? registrationName(
    String? value, {
    bool company = false,
    bool surname = false,
  }) {
    final text = (value ?? '').trim();
    if (company && surname && text.isEmpty) return null;
    final pattern = company
        ? RegExp(r"^[A-Za-z0-9&.,' -]+$")
        : RegExp(r"^[A-Za-z' -]+$");
    if (text.isEmpty || !pattern.hasMatch(text)) {
      return company
          ? 'Please enter a valid company name.'
          : surname
          ? 'Please enter a valid surname.'
          : 'Please enter a valid first name.';
    }
    return FormValidation.text(
      text,
      company
          ? 'Company Name'
          : surname
          ? 'Surname'
          : 'First Name',
      maxLength: company
          ? 160
          : surname
          ? 40
          : 20,
    );
  }

  static String? registrationEmail(String? value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch((value ?? '').trim())
      ? text(value, 'Email', maxLength: 254)
      : 'Please enter a valid email address.';

  static String? contactEmail(String? value) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return 'Email is required.';
    if (text.length > 254) return 'Email can be at most 254 characters';
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(text)
        ? null
        : 'Please enter a valid email address.';
  }

  static String? contactSubject(String? value) {
    final error = text(value, 'Subject', required: true, minLength: 3);
    if (error != null) return error;
    return (value ?? '').length > contactSubjectCharacterLimit
        ? contactSubjectLimitMessage
        : null;
  }

  static String? contactMessage(String? value) {
    final error = text(value, 'Message', required: true, minLength: 10);
    if (error != null) return error;
    return (value ?? '').length > contactMessageCharacterLimit
        ? contactMessageLimitMessage
        : null;
  }

  static TextInputFormatter registrationNameFormatter({
    required bool company,
  }) => FilteringTextInputFormatter.allow(
    company ? RegExp(r"[A-Za-z0-9&.,' -]") : RegExp(r"[A-Za-z' -]"),
  );

  static const candidateUrlLimit = 160;
  static const candidateSocialPlatforms = [
    'LinkedIn',
    'Twitter',
    'Facebook',
    'TikTok',
    'Instagram',
    'Upwork',
    'Fiverr',
    'Portfolio',
  ];

  static String? candidateSocialUrl(String? value, String platform) {
    if (value == null || value.isEmpty) return null;
    final error = url(value, maxLength: candidateUrlLimit);
    if (error != null) return error;
    final uri = Uri.parse(value.trim());
    if (!['http', 'https'].contains(uri.scheme.toLowerCase()) ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      return 'Please enter a valid HTTP or HTTPS URL';
    }
    const hosts = <String, List<String>>{
      'linkedin': ['linkedin.com'],
      'twitter': ['twitter.com', 'x.com'],
      'x': ['twitter.com', 'x.com'],
      'facebook': ['facebook.com', 'fb.com'],
      'tiktok': ['tiktok.com'],
      'instagram': ['instagram.com'],
      'upwork': ['upwork.com'],
      'fiverr': ['fiverr.com'],
    };
    final allowed =
        hosts[platform.trim().toLowerCase().replaceFirst(
          RegExp(r'\s+url$'),
          '',
        )];
    final host = uri.host.toLowerCase().replaceFirst(RegExp(r'\.$'), '');
    if (allowed != null &&
        !allowed.any((domain) => host == domain || host.endsWith('.$domain'))) {
      return 'Please enter a valid $platform URL';
    }
    return null;
  }

  static bool hasEducationContent(Map<String, dynamic> edu) =>
      [
        'institution',
        'degree',
        'fieldOfStudy',
        'country',
        'city',
        'startDate',
        'graduationDate',
      ].any((key) => (edu[key] ?? '').toString().trim().isNotEmpty) ||
      edu['presentlyAttendHere'] == true;

  static String? url(String? value, {int? maxLength}) {
    if (value == null || value.isEmpty) return null;
    final text = value.trim();
    if (text.isEmpty) return 'Please enter a valid URL';
    final lengthError = FormValidation.text(text, 'URL', maxLength: maxLength);
    if (lengthError != null) return lengthError;
    // Web z.string().url() accepts absolute URLs, not bare domains. HTTP(S)
    // URLs also need a hostname. Do not silently prepend a scheme or strip text.
    if (RegExp(r'\s').hasMatch(text)) return 'Please enter a valid URL';
    try {
      final uri = Uri.parse(text);
      if (!uri.hasScheme || uri.scheme.isEmpty || uri.path == text) {
        return 'Please enter a valid URL';
      }
      if ((uri.scheme == 'http' ||
              uri.scheme == 'https' ||
              uri.scheme == 'ftp') &&
          (!uri.hasAuthority || uri.host.isEmpty)) {
        return 'Please enter a valid URL';
      }
      if (uri.hasAuthority) uri.port; // Reject malformed/out-of-range ports.
      if (uri.hasPort && uri.port > 65535) return 'Please enter a valid URL';
      return null;
    } on FormatException {
      return 'Please enter a valid URL';
    }
  }

  /// All mobile About fields require 1-1400 characters, on creation and editing.
  static String? about(String? value) {
    final error = text(value, 'About section', required: true);
    if (error != null) return error;
    return (value ?? '').length > aboutCharacterLimit
        ? aboutLimitMessage
        : null;
  }

  static List<TextInputFormatter> limit(int? length) => [
    if (length != null) LengthLimitingTextInputFormatter(length),
  ];

  static String? amount(String? value, {int? maxLength = 50}) {
    final text = (value ?? '').trim();
    if (text.isEmpty) return null;
    if (!RegExp(r'^(?:[0-9]+(?:\.[0-9]*)?|\.[0-9]+)$').hasMatch(text)) {
      return 'Please enter a valid compensation amount';
    }
    return FormValidation.text(text, 'Compensation', maxLength: maxLength);
  }

  static List<TextInputFormatter> amountFormatters({int? maxLength = 50}) => [
    // The web amount input strips everything except digits and the decimal
    // point; currency selection is a separate field.
    FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
    TextInputFormatter.withFunction(
      (oldValue, newValue) =>
          RegExp(r'^[0-9]*(?:\.[0-9]*)?$').hasMatch(newValue.text)
          ? newValue
          : oldValue,
    ),
    ...limit(maxLength),
  ];

  static String? countLimit(int count, int max, String label) =>
      count > max ? 'You can add at most $max $label' : null;

  static String? recruiter({
    required String firstName,
    String surname = '',
    required String title,
    required String country,
    required String bio,
    required List<String> socialUrls,
    String? emailAddress,
  }) => <String?>[
    text(firstName, 'First name', required: true, maxLength: 20),
    text(surname, 'Surname', maxLength: 40),
    text(title, 'Current position', required: true, maxLength: 100),
    text(country, 'Country', required: true),
    if (emailAddress != null) email(emailAddress),
    about(bio),
    for (final value in socialUrls) url(value),
  ].whereType<String>().firstOrNull;

  static String? company({
    required bool creating,
    required String name,
    required String emailAddress,
    required String country,
    required String city,
    required String zipcode,
    required String industry,
    required String aboutUs,
    required List<String> socialUrls,
  }) => <String?>[
    text(name, 'Company name', required: true, maxLength: 160),
    email(emailAddress, maxLength: 254),
    text(country, 'Country', required: true, maxLength: creating ? 50 : null),
    text(city, 'City', required: true, maxLength: creating ? 50 : null),
    text(zipcode, 'Zip code', maxLength: creating ? 20 : null),
    text(
      industry,
      'Industry',
      required: true,
      maxLength: creating ? 100 : null,
    ),
    about(aboutUs),
    for (final value in socialUrls) url(value),
  ].whereType<String>().firstOrNull;

  static String? job({
    bool creating = true,
    required String title,
    required String category,
    required String role,
    required String compensation,
    required String website,
    required List<String> questions,
    String department = '',
    int? vacancy,
    int? categoryMaxLength = 50,
    String? country,
    String? city,
  }) => <String?>[
    text(title, 'Job title', required: creating, maxLength: 100),
    text(department, 'Department', maxLength: creating ? 100 : null),
    text(
      category,
      'Category',
      required: creating,
      maxLength: creating ? categoryMaxLength : null,
    ),
    if (vacancy != null && vacancy < 1) 'Vacancy must be at least 1',
    if (vacancy != null && vacancy > 100) 'Vacancy cannot exceed 100',
    text(role, 'Role', maxLength: creating ? 100 : null),
    text(compensation, 'Compensation', maxLength: creating ? 50 : null),
    if (country != null)
      text(
        country,
        'Country',
        required: creating,
        maxLength: creating ? 100 : null,
      ),
    if (city != null)
      text(city, 'City', required: creating, maxLength: creating ? 100 : null),
    url(website, maxLength: creating ? 200 : null),
    for (final value in questions)
      text(value, 'Question', maxLength: creating ? 500 : null),
  ].whereType<String>().firstOrNull;

  static String? dateOrder(String? start, String? end, {bool current = false}) {
    if (current ||
        start == null ||
        end == null ||
        start.isEmpty ||
        end.isEmpty) {
      return null;
    }
    DateTime? parse(String value) {
      final match = RegExp(r'^(\d{1,2})/(\d{4})$').firstMatch(value);
      if (match != null) {
        final month = int.parse(match[1]!);
        if (month < 1 || month > 12) return null;
        return DateTime(int.parse(match[2]!), month);
      }
      return DateTime.tryParse(value);
    }

    final from = parse(start);
    final to = parse(end);
    return from != null && to != null && to.isBefore(from)
        ? 'End date cannot be earlier than start date'
        : null;
  }

  static String? candidate({
    required bool creating,
    required String firstName,
    required String lastName,
    required String emailAddress,
    required String country,
    required String city,
    required String aboutUs,
    required List<String> socialUrls,
    List<String> socialPlatforms = const [],
    required List<String> skills,
    required List<String> languages,
    required List<String> certifications,
    required List<Map<String, dynamic>> experiences,
    required List<Map<String, dynamic>> education,
    required List<Map<String, dynamic>> awards,
  }) {
    final errors = <String?>[
      text(firstName, 'First name', required: true, maxLength: 20),
      text(lastName, 'Last name', required: true, maxLength: 40),
      email(emailAddress, maxLength: creating ? 254 : null),
      text(
        country,
        'Country',
        required: creating,
        maxLength: creating ? 100 : null,
      ),
      text(city, 'City', required: creating, maxLength: creating ? 100 : null),
      about(aboutUs),
      for (var i = 0; i < socialUrls.length; i++)
        candidateSocialUrl(
          socialUrls[i],
          i < socialPlatforms.length ? socialPlatforms[i] : 'Website',
        ),
      if (skills.isEmpty || skills.every((skill) => skill.trim().isEmpty))
        'At least one skill is required',
      countLimit(skills.length, 30, 'skills'),
      for (final skill in skills)
        text(skill, 'Each skill', required: true, maxLength: 100),
      if (creating) ...[
        countLimit(skills.length, 30, 'skills'),
        countLimit(
          socialUrls.where((value) => value.trim().isNotEmpty).length,
          20,
          'social links',
        ),
        countLimit(experiences.length, 20, 'experiences'),
        countLimit(awards.length, 20, 'awards'),
        countLimit(certifications.length, 50, 'certifications'),
        countLimit(languages.length, 20, 'languages'),
        for (final value in skills)
          text(value, 'Each skill', required: true, maxLength: 100),
        for (final value in certifications)
          text(value, 'Each certification', maxLength: 100),
        for (final value in languages)
          text(value, 'Each language', maxLength: 50),
      ],
      countLimit(education.length, 20, 'education entries'),
    ];
    for (final exp in experiences) {
      final company = (exp['companyName'] ?? '').toString();
      final position = (exp['jobTitle'] ?? '').toString();
      errors.add(text(company, 'Company Name', maxLength: 160));
      errors.add(text(position, 'Job Title', maxLength: 100));
      final current = exp['presentlyWorkHere'] == true;
      final end = (exp['endDate'] ?? '').toString();
      if (company.isNotEmpty &&
          position.isNotEmpty &&
          !current &&
          end.isEmpty) {
        errors.add('End date is required unless Current Position is checked');
      }
      errors.add(
        text(
          exp['description']?.toString(),
          'Job description',
          maxLength: 1400,
        ),
      );
      if (!creating) {
        errors.add(
          dateOrder(exp['startDate']?.toString(), end, current: current),
        );
      }
      if (creating) {
        for (final entry in {
          'companyName': 160,
          'jobTitle': 100,
          'country': 100,
          'city': 100,
          'zip': 20,
          'description': 1400,
          'jobCategory': 50,
          'startDate': 30,
          'endDate': 30,
        }.entries) {
          errors.add(
            text(exp[entry.key]?.toString(), entry.key, maxLength: entry.value),
          );
        }
      }
    }
    for (final edu in education) {
      if (!hasEducationContent(edu) && edu['_id'] == null) continue;
      errors.add(
        text(
          edu['institution']?.toString(),
          'Institution name',
          required: true,
          maxLength: 150,
        ),
      );
      if ((edu['institution'] ?? '').toString().isNotEmpty &&
          (edu['startDate'] ?? '').toString().isNotEmpty &&
          edu['presentlyAttendHere'] != true &&
          (edu['graduationDate'] ?? '').toString().isEmpty) {
        errors.add('Graduation date is required unless currently studying');
      }
      for (final entry in {
        'institution': 150,
        'degree': 100,
        'fieldOfStudy': 100,
        'country': 100,
        'city': 100,
        'startDate': 30,
        'graduationDate': 30,
      }.entries) {
        errors.add(
          text(edu[entry.key]?.toString(), entry.key, maxLength: entry.value),
        );
      }
    }
    {
      for (final award in awards) {
        for (final entry in {
          'title': 150,
          'programName': 150,
          'programeName': 150,
          'date': 30,
          'description': 500,
        }.entries) {
          errors.add(
            text(
              award[entry.key]?.toString(),
              entry.key,
              maxLength: entry.value,
            ),
          );
        }
      }
    }
    return errors.whereType<String>().firstOrNull;
  }
}

/// Rejects over-limit typing and paste while allowing existing long text to
/// be repaired. Never truncates a saved value when a form opens.
class CharacterLimitFormatter extends TextInputFormatter {
  CharacterLimitFormatter(this.maxLength);
  final int maxLength;
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) =>
      newValue.text.length <= maxLength ||
          newValue.text.length < oldValue.text.length
      ? newValue
      : oldValue;
}

class AboutCharacterLimitFormatter extends CharacterLimitFormatter {
  AboutCharacterLimitFormatter() : super(FormValidation.aboutCharacterLimit);
}

class ContactMessageCharacterLimitFormatter extends CharacterLimitFormatter {
  ContactMessageCharacterLimitFormatter()
    : super(FormValidation.contactMessageCharacterLimit);
}

class ContactSubjectCharacterLimitFormatter extends CharacterLimitFormatter {
  ContactSubjectCharacterLimitFormatter()
    : super(FormValidation.contactSubjectCharacterLimit);
}
