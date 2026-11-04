import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/services/deep_link_service.dart';

void main() {
  group('customPageSlugFromUri', () {
    test('matches the EVPitch custom page URL', () {
      expect(
        customPageSlugFromUri(
          Uri.parse('https://evpitch.com/pages/community-guidelines'),
        ),
        'community-guidelines',
      );
    });

    test('decodes the route segment', () {
      expect(
        customPageSlugFromUri(
          Uri.parse('https://evpitch.com/pages/mobile%20policy'),
        ),
        'mobile policy',
      );
    });

    test('ignores other hosts and routes', () {
      expect(
        customPageSlugFromUri(
          Uri.parse('https://example.com/pages/community-guidelines'),
        ),
        isNull,
      );
      expect(
        customPageSlugFromUri(Uri.parse('https://evpitch.com/about')),
        isNull,
      );
    });
  });

  group('appRouteFromUri', () {
    test('opens shared job URLs, ignoring tracking queries and fragments', () {
      expect(
        appRouteFromUri(
          Uri.parse(
            'https://evpitch.com/alljobs/69dd0cb04bc0dac637514d04?source=share#details',
          ),
        ),
        '/alljobs/69dd0cb04bc0dac637514d04',
      );
      expect(
        appRouteFromUri(Uri.parse('http://evpitch.com/alljobs/job-1')),
        '/alljobs/job-1',
      );
    });

    test('preserves existing custom page links', () {
      expect(
        appRouteFromUri(Uri.parse('https://evpitch.com/pages/mobile%20policy')),
        '/pages/mobile%20policy',
      );
    });

    test('ignores unsupported hosts, schemes, and malformed job paths', () {
      for (final url in [
        'https://example.com/alljobs/job-1',
        'https://evpitch.com.example.com/alljobs/job-1',
        'evpitch://evpitch.com/alljobs/job-1',
        'https://evpitch.com/alljobs/',
        'https://evpitch.com/alljobs/job-1/extra',
        'https://evpitch.com/alljobs/job%2F1',
        'https://evpitch.com/alljobs/job%3Fadmin=true',
        'https://evpitch.com/alljobs/job%23details',
        'https://evpitch.com/login',
      ]) {
        expect(appRouteFromUri(Uri.parse(url)), isNull, reason: url);
      }
    });
  });
}
