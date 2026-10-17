import 'dart:convert';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import '../network/constants/api_constants.dart';
import '../utils/qualification_catalog.dart';

class QualificationCatalogService {
  static final items = defaultQualifications.toList().obs;
  static Future<void>? _pending;

  static Future<void> refresh() =>
      _pending ??= _load().whenComplete(() => _pending = null);

  static Future<void> _load() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiConstants.baseUrl}/qualifications'))
          .timeout(const Duration(seconds: 10));
      if (response.statusCode == 200) {
        items.assignAll(parseQualifications(jsonDecode(response.body)));
      }
    } catch (_) {
      // Retain the last catalog (or built-in options) while offline.
    }
  }

  static List<QualificationOption> options(String? selected) =>
      qualificationOptions(items.toList(), selected);
  static String label(String? value) =>
      qualificationLabel(value, items.toList());
}
