/// A pending invitation between a company and a recruiter. Recruiters see the
/// company's side of it, companies see the recruiter's.
class CompanyInviteModel {
  const CompanyInviteModel({
    required this.id,
    required this.name,
    this.imageUrl,
    this.detail = '',
    this.createdAt,
  });

  final String id;
  final String name;
  final String? imageUrl;
  final String detail;
  final DateTime? createdAt;

  factory CompanyInviteModel.received(Map<String, dynamic> json) {
    final company = _map(json['company']);
    return CompanyInviteModel(
      id: _text(json['_id']),
      name: _text(company['cname']),
      imageUrl: _text(company['clogo']),
      detail: [
        _text(company['industry']),
        _text(company['city']),
        _text(company['country']),
      ].where((part) => part.isNotEmpty).join(' · '),
      createdAt: DateTime.tryParse(_text(json['createdAt'])),
    );
  }

  factory CompanyInviteModel.sent(Map<String, dynamic> json) {
    final recruiter = _map(json['userId']);
    return CompanyInviteModel(
      id: _text(json['_id']),
      name: _text(recruiter['name']),
      imageUrl: _text(_map(recruiter['avatar'])['url']),
      createdAt: DateTime.tryParse(_text(json['createdAt'])),
    );
  }

  static String _text(dynamic value) => value?.toString().trim() ?? '';

  static Map<String, dynamic> _map(dynamic value) =>
      value is Map ? value.cast<String, dynamic>() : const {};
}
