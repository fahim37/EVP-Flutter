/// Parses the public country catalog, including countries without listed cities.
Map<String, List<String>> parseCountryCatalog(dynamic body) {
  if (body is! Map || body['data'] is! List) {
    throw const FormatException('Invalid country catalog');
  }
  final catalog = <String, List<String>>{};
  for (final item in body['data'] as List) {
    if (item is! Map) continue;
    final country = (item['country'] ?? '').toString().trim();
    if (country.isEmpty) continue;
    final rawCities = item['cities'];
    catalog[country] =
        (rawCities is List ? rawCities : const [])
            .whereType<String>()
            .map((city) => city.trim())
            .where((city) => city.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
  }
  if (catalog.isEmpty) throw const FormatException('Empty country catalog');
  return catalog;
}
