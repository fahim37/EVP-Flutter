import '../data/models/content_page.dart';

const builtInContentTypes = <String>[
  'about',
  'privacy',
  'candidate',
  'recruiter',
  'company',
  'terms',
];

bool isCustomPage(ContentPageIdentity page) {
  final type = page.type;
  return type != null &&
      type.isNotEmpty &&
      !page.isSystem &&
      !builtInContentTypes.contains(type);
}

// Published website pages can also include web-only payment integrations.
// Keep those entries out of the mobile sidebar.
bool isMobileSidebarPage(ContentPageSummary page) {
  final webPaymentProvider = RegExp(
    r'\b(pay\s*pal|stripe)\b',
    caseSensitive: false,
  );
  return isCustomPage(page) &&
      !webPaymentProvider.hasMatch('${page.type ?? ''} ${page.title}');
}
