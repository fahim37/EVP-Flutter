import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../../core/network/constants/api_constants.dart';
import '../models/site_footer.dart';

/// Loads the footer published on the website. Never throws: the built-in
/// footer is used when nothing is published or the API can't be reached.
Future<SiteFooter> fetchSiteFooter({http.Client? client}) async {
  final http.Client connection = client ?? http.Client();
  try {
    final response = await connection
        .get(
          Uri.parse('${ApiConstants.baseUrl}/homepage'),
          headers: const {'Accept': 'application/json'},
        )
        .timeout(const Duration(seconds: 10));
    if (response.statusCode != 200) return const SiteFooter();
    final body = jsonDecode(utf8.decode(response.bodyBytes));
    final data = body is Map ? body['data'] : null;
    final footer = data is Map ? data['footer'] : null;
    return footer is Map<String, dynamic>
        ? SiteFooter.fromJson(footer)
        : const SiteFooter();
  } catch (_) {
    return const SiteFooter();
  } finally {
    if (client == null) connection.close();
  }
}
