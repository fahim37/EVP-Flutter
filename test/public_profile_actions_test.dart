import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:giveandtake/core/network/api_client.dart';
import 'package:giveandtake/core/network/models/network_failure.dart';
import 'package:giveandtake/core/network/models/network_success.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/public_view/services/public_profile_follow_service.dart';
import 'package:giveandtake/features/public_view/services/public_profile_share_service.dart';
import 'package:giveandtake/features/public_view/widgets/public_profile_action_row.dart';
import 'package:giveandtake/features/public_view/widgets/public_profile_header.dart';

class _Storage implements AuthStorageService {
  String? userId = 'viewer';
  @override
  Future<String?> getUserId() async => userId;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api implements ApiClient {
  final requests = <Invocation>[];
  bool followed = false;
  NetworkFailure? failure;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    requests.add(invocation);
    return _respond(invocation);
  }

  Future<Either<NetworkFailure, NetworkSuccess<Map<String, dynamic>>>> _respond(
    Invocation invocation,
  ) async {
    if (failure != null) return Left(failure!);
    final endpoint = invocation.positionalArguments.first as String;
    Map<String, dynamic> data = {};
    if (invocation.memberName == #post) followed = true;
    if (invocation.memberName == #delete) followed = false;
    if (endpoint.endsWith('/user/single')) {
      data = {
        'following': [
          if (followed) {'_id': 'target'},
        ],
      };
    } else if (endpoint.contains('/following/count')) {
      data = {'count': followed ? 1 : 0};
    }
    return Right(NetworkSuccess(data: data, message: 'OK', statusCode: 200));
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('dev.fluttercommunity.plus/share');
  final shares = <MethodCall>[];

  setUp(() {
    shares.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          shares.add(call);
          return 'shared';
        });
  });
  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  for (final company in [false, true]) {
    final path = company ? 'cmp' : 'rp';
    testWidgets('$path header taps follow, unfollow and share the profile', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final api = _Api();
      final service = PublicProfileFollowService(
        apiClient: api,
        authStorageService: _Storage(),
      );
      bool following = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  PublicProfileHeader(
                    banner: const ColoredBox(color: Colors.blue),
                    avatar: const ColoredBox(color: Colors.grey),
                    actions: PublicProfileActionRow(
                      isFollowing: following,
                      showShare: true,
                      onFollow: () async {
                        final next = company
                            ? await service.toggleCompany(
                                targetUserId: 'target',
                                companyObjectId: 'company-object',
                                currentlyFollowing: following,
                              )
                            : await service.toggleRecruiter(
                                targetUserId: 'target',
                                currentlyFollowing: following,
                              );
                        setState(() => following = next);
                      },
                      onShare: () => PublicProfileShareService.share(
                        context: context,
                        path: path,
                        slug: 'public-profile',
                        name: 'Example Profile',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      // A painted control below the old 200px Stack could not receive this tap.
      expect(tester.getTopLeft(find.text('Follow')).dy, greaterThan(200));
      await tester.tap(find.text('Follow'));
      await tester.pumpAndSettle();
      expect(find.text('Unfollow'), findsOneWidget);
      expect(api.requests.first.memberName, #post);
      expect(api.requests.first.namedArguments[#data], {
        'userId': 'viewer',
        'recruiterId': 'target',
        if (company) 'companyId': 'company-object',
      });
      expect(await service.isFollowing('target'), isTrue);
      expect(await service.followerCount('target'), 1);
      await tester.tap(find.text('Unfollow'));
      await tester.pumpAndSettle();
      expect(find.text('Follow'), findsOneWidget);
      expect(
        api.requests.any((request) => request.memberName == #delete),
        isTrue,
      );
      expect(await service.isFollowing('target'), isFalse);
      await tester.tap(find.byIcon(Icons.share));
      await tester.pumpAndSettle();
      expect(
        shares.single.arguments['text'],
        contains('https://evpitch.com/$path/public-profile'),
      );
      expect(shares.single.arguments['originWidth'], greaterThan(0));
      expect(shares.single.arguments['originHeight'], greaterThan(0));
    });
  }

  testWidgets(
    'narrow header wraps large follower count and keeps actions tappable',
    (tester) async {
      var follows = 0;
      var shares = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(splashFactory: InkRipple.splashFactory),
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: PublicProfileHeader(
                banner: const SizedBox(),
                avatar: const SizedBox(),
                actions: PublicProfileActionRow(
                  followerCount: 1000000,
                  showShare: true,
                  onFollow: () => follows++,
                  onShare: () => shares++,
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Follow'));
      await tester.tap(find.byIcon(Icons.share));
      expect(follows, 1);
      expect(shares, 1);
      expect(tester.takeException(), isNull);
    },
  );

  test('rejects anonymous and self follow without sending a request', () async {
    final api = _Api();
    final storage = _Storage();
    final service = PublicProfileFollowService(
      apiClient: api,
      authStorageService: storage,
    );
    for (final viewer in [null, 'target']) {
      storage.userId = viewer;
      await expectLater(
        service.toggleRecruiter(
          targetUserId: 'target',
          currentlyFollowing: false,
        ),
        throwsA(isA<PublicProfileFollowException>()),
      );
    }
    expect(api.requests, isEmpty);
  });

  test(
    'only reconciles the backend duplicate and missing-follow errors',
    () async {
      final api = _Api();
      final service = PublicProfileFollowService(
        apiClient: api,
        authStorageService: _Storage(),
      );
      api.failure = const ServerFailure(
        message: 'Already following',
        statusCode: 409,
      );
      expect(
        await service.toggleRecruiter(
          targetUserId: 'target',
          currentlyFollowing: false,
        ),
        isTrue,
      );
      api.failure = const ServerFailure(
        message: 'Follow entry not found',
        statusCode: 404,
      );
      expect(
        await service.toggleRecruiter(
          targetUserId: 'target',
          currentlyFollowing: true,
        ),
        isFalse,
      );
      api.failure = const ServerFailure(
        message: 'Token not found',
        statusCode: 404,
      );
      await expectLater(
        service.toggleRecruiter(
          targetUserId: 'target',
          currentlyFollowing: true,
        ),
        throwsA(isA<PublicProfileFollowException>()),
      );
    },
  );

  testWidgets('share failure offers a working copy-link fallback', (
    tester,
  ) async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          channel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(splashFactory: InkRipple.splashFactory),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => PublicProfileShareService.share(
                context: context,
                path: 'rp',
                slug: 'recruiter name',
                name: 'Recruiter',
              ),
              child: const Text('Share'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    expect(
      find.text('https://evpitch.com/rp/recruiter%20name'),
      findsOneWidget,
    );
    Map<dynamic, dynamic>? copied;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            copied = call.arguments as Map;
          }
          return null;
        });
    addTearDown(
      () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null),
    );
    await tester.tap(find.text('Copy link'));
    await tester.pumpAndSettle();
    expect(copied?['text'], 'https://evpitch.com/rp/recruiter%20name');
  });
}
