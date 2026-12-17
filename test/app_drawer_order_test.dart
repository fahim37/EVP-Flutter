import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:giveandtake/core/network/services/auth_storage_service.dart';
import 'package:giveandtake/features/Home/presentation/controllers/candidate_dashboard_controller.dart';
import 'package:giveandtake/features/Home/presentation/widgets/app_drawer.dart';
import 'package:giveandtake/features/auth/domain/repo/auth_repo.dart';
import 'package:giveandtake/features/auth/presentation/controller/auth_controller.dart';
import 'package:giveandtake/features/company/data/model/candidate_resume_response_model.dart';
import 'package:giveandtake/features/content_pages/data/models/content_page.dart';
import 'package:giveandtake/features/content_pages/data/repositories/content_pages_repository.dart';
import 'package:giveandtake/features/search/domain/repo/search_repository.dart';
import 'package:giveandtake/features/search/presentation/controller/search_controller.dart';

class _AuthRepo implements AuthRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Search implements SearchRepository {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Pages implements ContentPagesRepository {
  @override
  Future<List<ContentPageSummary>> fetchPublishedPages({
    bool forceRefresh = false,
  }) async => const [];
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Candidate extends GetxController
    implements CandidateDashboardController {
  @override
  final resumeData = Rxn<CandidateResumeResponseModel>();
  @override
  final isLoadingResume = false.obs;
  @override
  Future<void> fetchResume(String userId) async {}
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    Get.testMode = true;
    FlutterSecureStorage.setMockInitialValues({});
  });
  tearDown(() async => Get.reset());

  Future<List<String>> menu(WidgetTester tester, {required bool login}) async {
    tester.view.physicalSize = const Size(360, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final storage = AuthStorageService();
    if (login) {
      await storage.storeAuthData(
        accessToken: 'test-token',
        refreshToken: 'test-refresh',
        userId: 'test-user',
        userRole: 'candidate',
      );
    }
    Get.put<AuthStorageService>(storage);
    Get.put(AuthController(_AuthRepo(), storage));
    Get.put(GlobalSearchController(_Search()));
    Get.put<ContentPagesRepository>(_Pages());
    Get.put<CandidateDashboardController>(_Candidate());
    await tester.pumpWidget(
      const GetMaterialApp(home: Scaffold(body: AppDrawer())),
    );
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump();

    for (final tile in find.byType(ListTileForNav).evaluate()) {
      expect(tile.size!.height, greaterThanOrEqualTo(48));
    }
    expect(tester.takeException(), isNull);
    return [
      for (final text in tester.widgetList<Text>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Text),
        ),
      ))
        ?text.data,
    ];
  }

  testWidgets('menu follows the website, with My Account above Logout', (
    tester,
  ) async {
    final items = await menu(tester, login: true);
    expect(items.sublist(items.indexOf('BROWSE')), [
      'BROWSE',
      'Jobs',
      'Blogs',
      'About Us',
      'HELP & INFO',
      'Frequently Asked Questions',
      'Contact Us',
      'MORE',
      'Privacy Policy',
      'Terms & Conditions',
      'MY ACCOUNT',
      'My Profile',
      'Elevator Video Pitch',
      'Job History',
      'Payment History',
      'All Plans',
      'Bookmarked Jobs',
      'Change Password',
      'Logout',
    ]);
  });

  testWidgets('visitors see no account items', (tester) async {
    final items = await menu(tester, login: false);
    expect(items, isNot(contains('MY ACCOUNT')));
    expect(items, isNot(contains('My Profile')));
    expect(items.last, 'Login');
  });
}
