import 'dart:async';

import 'package:app_links/app_links.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

String? customPageSlugFromUri(Uri uri) {
  if (!const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
      uri.host.toLowerCase() != 'evpitch.com' ||
      uri.pathSegments.length != 2 ||
      uri.pathSegments.first != 'pages') {
    return null;
  }

  final slug = uri.pathSegments[1].trim();
  return slug.isEmpty ? null : slug;
}

String? appRouteFromUri(Uri uri) {
  final slug = customPageSlugFromUri(uri);
  if (slug != null) return '/pages/${Uri.encodeComponent(slug)}';
  if (!const ['http', 'https'].contains(uri.scheme.toLowerCase()) ||
      uri.host.toLowerCase() != 'evpitch.com' ||
      uri.pathSegments.length != 2 ||
      uri.pathSegments.first != 'alljobs') {
    return null;
  }
  final id = uri.pathSegments[1];
  if (!RegExp(r'^[A-Za-z0-9_-]+$').hasMatch(id)) return null;
  return '/alljobs/$id';
}

class DeepLinkService {
  DeepLinkService._();

  static final DeepLinkService instance = DeepLinkService._();

  StreamSubscription<Uri>? _subscription;
  String? _pendingRoute;
  bool _isAppReady = false;

  void initialize() {
    if (_subscription != null) return;
    _subscription = AppLinks().uriLinkStream.listen(
      _handleUri,
      onError: (_) {},
    );
  }

  void markAppReady() {
    _isAppReady = true;
    _openPendingPage();
  }

  void _handleUri(Uri uri) {
    final route = appRouteFromUri(uri);
    if (route == null) return;

    _pendingRoute = route;
    _openPendingPage();
  }

  void _openPendingPage() {
    final route = _pendingRoute;
    if (!_isAppReady || route == null) return;

    _pendingRoute = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (Get.currentRoute != route) Get.toNamed(route);
    });
  }
}
