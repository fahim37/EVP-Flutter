import 'dart:convert';

import 'package:http/http.dart' as http;

import '../constants/api_constants.dart';
import 'auth_storage_service.dart';

/// Resolves an elevator-pitch master playlist URL for native HLS players.
///
/// Native players (especially iOS AVPlayer) do not reliably copy an
/// Authorization header to variant playlists, encryption keys, and segments.
/// Private pitches therefore use the API's short-lived `?t=` playback token.
class PitchPlaybackService {
  const PitchPlaybackService._();

  static String? profileStreamUrl({
    required String? id,
    required String? status,
    required String? processingState,
    required String? hlsUrl,
  }) {
    final pitchId = id?.trim();
    if (pitchId == null ||
        pitchId.isEmpty ||
        status != 'active' ||
        processingState != 'ready' ||
        hlsUrl?.trim().isNotEmpty != true) {
      return null;
    }
    return '${ApiConstants.baseUrl}/elevator-pitch/stream/'
        '${Uri.encodeComponent(pitchId)}';
  }

  static Future<String> resolve(
    String streamUrl, {
    Map<String, String>? httpHeaders,
  }) async {
    final streamUri = Uri.parse(streamUrl);
    final pitchId = _pitchIdFrom(streamUri);
    if (pitchId == null) return _withoutLegacyToken(streamUri).toString();

    // A caller may already have resolved this URL during the current session.
    // Keep the scoped token, but always remove an old login-token parameter.
    if ((streamUri.queryParameters['t'] ?? '').isNotEmpty) {
      return _withoutLegacyToken(streamUri).toString();
    }

    String? accessToken = _bearerToken(httpHeaders);
    // Support an old caller long enough to exchange its login JWT for the
    // correct short-lived token. The JWT is never returned to the media player.
    accessToken ??= streamUri.queryParameters['token'];
    accessToken ??= await AuthStorageService().getAccessToken();

    if (accessToken == null || accessToken.trim().isEmpty) {
      // Recruiter/company pitches are public and do not need a token.
      return _withoutLegacyToken(streamUri).toString();
    }

    final endpoint = Uri.parse(
      '${ApiConstants.baseUrl}/elevator-pitch/playback-token/'
      '${Uri.encodeComponent(pitchId)}',
    );
    final response = await http
        .get(
          endpoint,
          headers: {
            'Accept': 'application/json',
            'Authorization': 'Bearer ${accessToken.trim()}',
          },
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode != 200) {
      throw PitchPlaybackException(
        response.statusCode == 401
            ? 'Your session has expired. Please sign in again.'
            : response.statusCode == 403
            ? 'You do not have access to this video.'
            : response.statusCode == 404
            ? 'This video is no longer available.'
            : 'Unable to authorize video playback.',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const PitchPlaybackException('Invalid playback response.');
    }

    final cleanUri = _withoutLegacyToken(streamUri);
    if (decoded['public'] == true) {
      final query = Map<String, String>.from(cleanUri.queryParameters)
        ..remove('t');
      return cleanUri
          .replace(queryParameters: query.isEmpty ? null : query)
          .toString();
    }

    final playbackToken = decoded['token'];
    if (playbackToken is! String || playbackToken.isEmpty) {
      throw const PitchPlaybackException('Playback token was not provided.');
    }

    return cleanUri
        .replace(
          queryParameters: {...cleanUri.queryParameters, 't': playbackToken},
        )
        .toString();
  }

  static String? _pitchIdFrom(Uri uri) {
    final streamIndex = uri.pathSegments.lastIndexOf('stream');
    if (streamIndex == -1 || streamIndex + 1 >= uri.pathSegments.length) {
      return null;
    }
    final pitchId = uri.pathSegments[streamIndex + 1].trim();
    return pitchId.isEmpty ? null : pitchId;
  }

  static String? _bearerToken(Map<String, String>? headers) {
    if (headers == null) return null;
    for (final entry in headers.entries) {
      if (entry.key.toLowerCase() != 'authorization') continue;
      const prefix = 'Bearer ';
      if (entry.value.startsWith(prefix)) {
        return entry.value.substring(prefix.length);
      }
    }
    return null;
  }

  static Uri _withoutLegacyToken(Uri uri) {
    final query = Map<String, String>.from(uri.queryParameters)
      ..remove('token');
    return uri.replace(queryParameters: query.isEmpty ? null : query);
  }
}

class PitchPlaybackException implements Exception {
  final String message;

  const PitchPlaybackException(this.message);

  @override
  String toString() => message;
}
