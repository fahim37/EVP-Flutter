import '../../../../core/constants/contact_information.dart';

class FooterLink {
  const FooterLink(this.label, this.href);

  final String label;
  final String href;

  static FooterLink? tryParse(Object? json) {
    if (json is! Map) return null;
    final label = json['label'], href = json['href'];
    if (label is! String || label.trim().isEmpty || href is! String) {
      return null;
    }
    return FooterLink(label.trim(), href.trim());
  }
}

class FooterColumn {
  const FooterColumn({required this.title, this.button, this.links = const []});

  final String title;
  final FooterLink? button;
  final List<FooterLink> links;

  static FooterColumn? tryParse(Object? json) {
    if (json is! Map) return null;
    final title = json['title'], links = json['links'];
    return FooterColumn(
      title: title is String ? title.trim() : '',
      button: FooterLink.tryParse(json['button']),
      links: links is List
          ? links.map(FooterLink.tryParse).nonNulls.toList()
          : const [],
    );
  }
}

/// The website footer's content, edited in the dashboard's homepage builder.
/// The defaults are shown until it loads, or when it can't be loaded.
class SiteFooter {
  const SiteFooter({
    this.tagline = 'Enabling smarter and more efficient talent screening',
    this.address = ContactInformation.address,
    this.email = ContactInformation.email,
    this.phone = ContactInformation.phone,
    this.columns = defaultColumns,
    this.showAppBadges = true,
    this.googlePlay =
        'https://play.google.com/store/apps/details?id=com.evpitchrecruitment.careers&pli=1',
    this.appStore =
        'https://apps.apple.com/us/app/evpitch-pro-recruitment-app/id6760217689',
    this.legal =
        'Elevator Video Pitch© Ltd. is registered in England in the United Kingdom at Companies House. Company Number 15978879.',
    this.copyright = '© {year} Elevator Video Pitch©. All rights reserved.',
  });

  static const _pitch = FooterLink(
    'Elevator Video Pitch©',
    '/elevator-video-pitch',
  );
  static const defaultColumns = [
    FooterColumn(
      title: 'For Candidates',
      button: _pitch,
      links: [FooterLink('Browse Jobs', '/alljobs')],
    ),
    FooterColumn(
      title: 'For Recruiters',
      button: _pitch,
      links: [FooterLink('Post a Job', '/add-job')],
    ),
    FooterColumn(
      title: 'For Companies',
      button: _pitch,
      links: [FooterLink('Post a Job', '/add-job')],
    ),
  ];

  final String tagline;
  final String address;
  final String email;
  final String phone;
  final List<FooterColumn> columns;
  final bool showAppBadges;
  final String googlePlay;
  final String appStore;
  final String legal;
  final String copyright;

  String copyrightFor(int year) => copyright.replaceAll('{year}', '$year');

  /// Like the website, anything missing falls back to the default.
  factory SiteFooter.fromJson(Map<String, dynamic> json) {
    const defaults = SiteFooter();
    String text(String key, String fallback) {
      final value = json[key];
      return value is String ? value.trim() : fallback;
    }

    final columns = json['columns'];
    final badges = json['showAppBadges'];
    return SiteFooter(
      tagline: text('tagline', defaults.tagline),
      address: text('address', defaults.address),
      email: text('email', defaults.email),
      phone: text('phone', defaults.phone),
      columns: columns is List
          ? columns.map(FooterColumn.tryParse).nonNulls.toList()
          : defaults.columns,
      showAppBadges: badges is bool ? badges : defaults.showAppBadges,
      googlePlay: text('googlePlay', defaults.googlePlay),
      appStore: text('appStore', defaults.appStore),
      legal: text('legal', defaults.legal),
      copyright: text('copyright', defaults.copyright),
    );
  }
}
