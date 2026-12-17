import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/features/Home/data/models/site_footer.dart';
import 'package:giveandtake/features/Home/data/repositories/site_footer_repository.dart';
import 'package:giveandtake/features/Home/presentation/widgets/home_footer.dart';
import 'package:giveandtake/features/chatbot/presentation/widgets/chatbot_overlay.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Widget _app(Widget child) => MaterialApp(
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  testWidgets('shows the website wording and links', (tester) async {
    tester.view.physicalSize = const Size(320, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final opened = <String>[];
    await tester.pumpWidget(
      _app(
        HomeFooter(load: () async => const SiteFooter(), onOpen: opened.add),
      ),
    );
    await tester.pump();

    for (final text in [
      'Enabling smarter and more efficient talent screening',
      '124 City Road, London EC1V 2NX',
      'clientsupport@evpitch.com',
      '+44 0203 954 2530',
      'For Candidates',
      'For Recruiters',
      'For Companies',
      'Elevator Video Pitch© Ltd. is registered in England in the United Kingdom at Companies House. Company Number 15978879.',
      '© ${DateTime.now().year} Elevator Video Pitch©. All rights reserved.',
    ]) {
      expect(find.text(text), findsOneWidget);
    }
    expect(find.text('Elevator Video Pitch©'), findsNWidgets(3));
    await tester.tap(find.text('Elevator Video Pitch©').first);
    await tester.tap(find.text('Browse Jobs'));
    await tester.tap(find.text('Post a Job').last);
    expect(opened, ['/elevator-video-pitch', '/alljobs', '/add-job']);
  });

  testWidgets('fills the width and keeps its text above the chat button', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    tester.view.padding = const FakeViewPadding(bottom: 24);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: ChatbotOverlay(
          child: Scaffold(
            body: SingleChildScrollView(
              child: HomeFooter(load: () async => const SiteFooter()),
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -3000),
    );
    await tester.pumpAndSettle();

    final footer = tester.getRect(find.byType(HomeFooter));
    expect([footer.left, footer.right, footer.bottom], [0, 360, 800]);
    final copyright = tester.getRect(find.textContaining('All rights'));
    final chat = tester.getRect(
      find.ancestor(
        of: find.byIcon(Icons.chat_bubble_outline_rounded),
        matching: find.byType(InkWell),
      ),
    );
    expect(copyright.bottom, lessThan(chat.top));
  });

  testWidgets(
    'shows only the store for the device',
    (tester) async {
      await tester.pumpWidget(
        _app(HomeFooter(load: () async => const SiteFooter())),
      );
      final apple = defaultTargetPlatform == TargetPlatform.iOS;
      expect(find.text('App Store'), apple ? findsOneWidget : findsNothing);
      expect(find.text('Google Play'), apple ? findsNothing : findsOneWidget);
    },
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
  );

  test('reads the published footer and keeps defaults for the rest', () async {
    final footer = await fetchSiteFooter(
      client: MockClient((request) async {
        expect(request.url.path, '/api/v1/homepage');
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'data': {
                'footer': {
                  'tagline': 'New tagline©',
                  'columns': [
                    {
                      'title': 'One',
                      'links': [
                        {'label': 'Blog', 'href': '/blogs'},
                        {'label': ''},
                      ],
                    },
                  ],
                },
              },
            }),
          ),
          200,
        );
      }),
    );
    expect(footer.tagline, 'New tagline©');
    expect(footer.columns.single.links.single.href, '/blogs');
    expect(footer.email, 'clientsupport@evpitch.com');
  });

  test('falls back to the built-in footer when the API fails', () async {
    final footer = await fetchSiteFooter(
      client: MockClient((_) async => throw http.ClientException('offline')),
    );
    expect(footer.columns, hasLength(3));
  });

  test('phone number is dialable', () {
    expect(dialableNumber('+44 0203 954 2530'), '+442039542530');
  });
}
